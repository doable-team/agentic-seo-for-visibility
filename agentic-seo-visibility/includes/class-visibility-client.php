<?php
/**
 * Talks to the Visibility backend.
 *
 * Storage:
 *   visibility_site_token   — long-lived shared secret returned from /pair
 *   visibility_project_id   — project this site is paired to
 *   visibility_project_name — human-readable project name (refreshed on heartbeat)
 *   visibility_company_id   — company that owns the project
 *   visibility_company_name — human-readable company name (refreshed on heartbeat)
 *   visibility_paired_at    — unix timestamp of pairing
 *   visibility_last_seen_at — unix timestamp of the last successful heartbeat
 */

if (!defined('ABSPATH')) {
  exit;
}

class Visibility_Client {

  /** Exchange a pairing code for a long-lived site token. */
  public static function pair($code) {
    $code = trim((string) $code);
    if ($code === '') {
      return new WP_Error('visibility_no_code', __('Please enter a pairing code.', 'agentic-seo-visibility'));
    }
    // The site key travels with every request, so a site is only paired over
    // https (#565). A local or test site can allow http in wp-config.php.
    if (!self::https_ok()) {
      return new WP_Error('visibility_https_required', __('This site\'s address starts with http://, so the key Visibility uses would travel unencrypted. Switch the site to https:// (Settings › General), then pair again. For a local test site, add define(\'VISIBILITY_ALLOW_HTTP\', true); to wp-config.php.', 'agentic-seo-visibility'));
    }

    $resp = wp_remote_post(visibility_api_base_url() . '/api/wordpress/plugin/pair', [
      'timeout' => 20,
      'headers' => [
        'Content-Type' => 'application/json',
        'Accept'       => 'application/json',
        'User-Agent'   => 'Visibility-WP-Plugin/' . VISIBILITY_PLUGIN_VERSION,
      ],
      'body' => wp_json_encode([
        'code'          => $code,
        'siteUrl'       => home_url('/'),
        'siteName'      => get_bloginfo('name'),
        'wpVersion'     => get_bloginfo('version'),
        'pluginVersion' => VISIBILITY_PLUGIN_VERSION,
      ]),
    ]);

    if (is_wp_error($resp)) {
      return $resp;
    }

    $status = wp_remote_retrieve_response_code($resp);
    $body   = json_decode(wp_remote_retrieve_body($resp), true);

    if ($status < 200 || $status >= 300) {
      $msg = isset($body['error']['message']) ? $body['error']['message'] : __('Pairing failed.', 'agentic-seo-visibility');
      return new WP_Error('visibility_pair_failed', $msg);
    }

    if (empty($body['siteToken']) || empty($body['projectId'])) {
      return new WP_Error('visibility_pair_bad_response', __('Unexpected response from Visibility.', 'agentic-seo-visibility'));
    }

    update_option('visibility_site_token', $body['siteToken'], false);
    // A fresh pairing starts without a half-done key rotation.
    delete_option(Visibility_Auth::PENDING);
    // New pairings only accept signed requests (#565), unless Visibility says otherwise.
    Visibility_Auth::set_required(!array_key_exists('requireSignature', $body) || !empty($body['requireSignature']));
    update_option('visibility_project_id', $body['projectId'], false);
    update_option('visibility_project_name', isset($body['projectName']) ? (string) $body['projectName'] : '', false);
    update_option('visibility_company_id', $body['companyId'] ?? '', false);
    update_option('visibility_company_name', isset($body['companyName']) ? (string) $body['companyName'] : '', false);
    if (!empty($body['siteId'])) {
      update_option('visibility_site_id', (string) $body['siteId'], false);
    }
    update_option('visibility_paired_at', time(), false);
    delete_option('visibility_disconnected_by_app');
    update_option('visibility_last_seen_at', time(), false);
    // The admin who connected the site is the default author (#275).
    if (get_current_user_id()) update_option('visibility_paired_by', get_current_user_id(), false);

    return [
      'projectId'   => $body['projectId'],
      'projectName' => $body['projectName'] ?? null,
      'companyId'   => $body['companyId'] ?? null,
      'companyName' => $body['companyName'] ?? null,
    ];
  }

  /** Forget the current pairing.
   *
   *  We notify Visibility's server first (so it removes the project's
   *  site row and stops dispatching to us) and then wipe local options.
   *  The server call is best-effort: even if Visibility is unreachable
   *  the local teardown still completes — the user can always re-pair
   *  later, and a stale row on the server gets cleaned up the next
   *  time they pair (which replaces the existing row). */
  public static function disconnect() {
    $token = self::site_token();
    if ($token !== '') {
      wp_remote_post(visibility_api_base_url() . '/api/wordpress/plugin/disconnect', [
        'timeout' => 10,
        'headers' => [
          'Authorization' => 'Bearer ' . $token,
          'Content-Type'  => 'application/json',
          'Accept'        => 'application/json',
          'User-Agent'    => 'Visibility-WP-Plugin/' . VISIBILITY_PLUGIN_VERSION,
        ],
        'body' => wp_json_encode([
          'pluginVersion' => VISIBILITY_PLUGIN_VERSION,
        ]),
        // Block briefly so the user sees an immediate "Disconnected"
        // confirmation, but never let server downtime stop the local
        // disconnect — any non-2xx is treated as success here.
      ]);
    }
    self::forget_pairing();
  }

  /** Wipe the pairing here (both disconnect paths). */
  public static function forget_pairing() {
    delete_option('visibility_site_token');
    Visibility_Auth::forget();
    delete_option('visibility_site_id');
    delete_option('visibility_project_id');
    delete_option('visibility_project_name');
    delete_option('visibility_company_id');
    delete_option('visibility_company_name');
    delete_option('visibility_paired_at');
    delete_option('visibility_last_seen_at');
  }

  /** True when the site is on https, or http is allowed with VISIBILITY_ALLOW_HTTP. */
  public static function https_ok() {
    if (defined('VISIBILITY_ALLOW_HTTP') && VISIBILITY_ALLOW_HTTP) return true;
    return wp_parse_url(home_url('/'), PHP_URL_SCHEME) === 'https';
  }

  public static function is_paired() {
    $token = get_option('visibility_site_token');
    return !empty($token);
  }

  public static function site_token() {
    return get_option('visibility_site_token', '');
  }

  /** Daily ping so Visibility can show "last seen" + the installed
   *  plugin version. Also refreshes the cached company + project
   *  names so the settings page stays in sync with renames upstream.
   *  Silently no-ops when the plugin isn't paired. */
  public static function heartbeat() {
    if (!self::is_paired()) {
      return new WP_Error('visibility_not_paired', __('Site is not paired.', 'agentic-seo-visibility'));
    }
    $resp = wp_remote_post(visibility_api_base_url() . '/api/wordpress/plugin/heartbeat', [
      'timeout' => self::timeout(10),
      'headers' => [
        'Authorization' => 'Bearer ' . self::site_token(),
        'Content-Type'  => 'application/json',
        'Accept'        => 'application/json',
        'User-Agent'    => 'Visibility-WP-Plugin/' . VISIBILITY_PLUGIN_VERSION,
      ],
      'body' => wp_json_encode([
        'pluginVersion' => VISIBILITY_PLUGIN_VERSION,
        'paused'        => Visibility_Policy::paused(),
        'pausedBy'      => Visibility_Policy::paused_by(),
      ]),
    ]);
    if (is_wp_error($resp)) {
      return $resp;
    }
    $status = wp_remote_retrieve_response_code($resp);
    if ($status < 200 || $status >= 300) {
      /* translators: %d: HTTP status code */
      return new WP_Error('visibility_heartbeat', sprintf(__('Visibility answered with error %d.', 'agentic-seo-visibility'), (int) $status));
    }
    $body = json_decode(wp_remote_retrieve_body($resp), true);
    if (!is_array($body)) {
      return new WP_Error('visibility_heartbeat', __('Visibility sent an answer this site could not read.', 'agentic-seo-visibility'));
    }
    if (isset($body['projectName'])) {
      update_option('visibility_project_name', (string) $body['projectName'], false);
    }
    if (isset($body['companyName'])) {
      update_option('visibility_company_name', (string) $body['companyName'], false);
    }
    if (!empty($body['siteId'])) {
      update_option('visibility_site_id', (string) $body['siteId'], false);
    }
    // The owner's switches, when the server includes them.
    Visibility_Policy::apply_flags($body);
    update_option('visibility_last_seen_at', time(), false);
    return true;
  }

  // ─── Work after the answer ────────────────────────────────────────────

  /** Seconds for calls made to Visibility while a visitor's or Visibility's request is open. */
  const QUICK_TIMEOUT = 3;
  /** True while queued work runs after the response: calls use QUICK_TIMEOUT. */
  public static $quick = false;
  private static $after = [];
  private static $buffer_level = 0;

  /**
   * Run $cb after the response has been sent (#569, #583). PHP-FPM and
   * LiteSpeed have a call for that; elsewhere (Apache mod_php) the page is
   * buffered from here on and sent with Content-Length and Connection: close
   * before the work starts, so the browser or Visibility is not kept waiting.
   * Call before any output (init, REST permission checks).
   *
   * That Content-Length is only right when no other plugin's output buffer
   * sits outside ours (#738): a cache or optimiser plugin that opened one
   * earlier rewrites the page after we measured it, so the length was wrong
   * (LiteSpeed Cache: the browser waited for bytes that never came; a buffer
   * that adds to the page: the page was cut off). On a page with such a
   * buffer nothing is buffered here and the work runs at the very end of the
   * request, after the whole page was sent; callers that must not keep a
   * visitor waiting check finishes_early() first. A REST answer (JSON, which
   * page caches and optimisers leave alone) keeps the early close (#583).
   */
  public static function after_response(callable $cb) {
    if (!self::$after) {
      if (!function_exists('fastcgi_finish_request') && !function_exists('litespeed_finish_request') && !headers_sent() && !(defined('WP_CLI') && WP_CLI) && !ini_get('zlib.output_compression') && (self::is_rest() || !self::outer_buffers()) && self::server_compression_off()) {
        ob_start();
        self::$buffer_level = ob_get_level();
      }
      // Before WordPress flushes every buffer (wp_ob_end_flush_all, priority 1).
      add_action('shutdown', [__CLASS__, 'finish_response'], 0);
      add_action('shutdown', [__CLASS__, 'run_after_response'], 100);
    }
    self::$after[] = $cb;
  }

  /**
   * Whether work queued with after_response() now runs after the response is
   * complete and closed, so nobody waits for it (#569, #738). False on Apache
   * mod_php when another plugin's output buffer is already open (or the page
   * can't be buffered): the work would hold the request open until it ends.
   */
  public static function finishes_early() {
    if (defined('WP_CLI') && WP_CLI) return true; // a command, not a visitor
    if (function_exists('fastcgi_finish_request') || function_exists('litespeed_finish_request')) return true;
    if (self::$buffer_level) return true; // already buffering for an earlier job
    return !headers_sent() && !ini_get('zlib.output_compression') && (self::is_rest() || !self::outer_buffers()) && self::server_compression_off();
  }

  /**
   * #992: Apache's mod_deflate (or mod_brotli) compressing the answer can't be
   * seen from PHP: it drops our Content-Length and sends the answer chunked, so
   * the caller waits until PHP ends. On Apache mod_php this answer is excluded
   * from it (the no-gzip / no-brotli variables both modules honour); true when
   * that worked, or when PHP doesn't run inside Apache. Without it the answer
   * can't be closed early, and nothing that would keep the caller waiting runs.
   * Only the answer that queues after-response work goes out uncompressed.
   */
  private static function server_compression_off() {
    static $off = null;
    if ($off !== null) return $off;
    if (PHP_SAPI !== 'apache2handler') return $off = true;
    if (!function_exists('apache_setenv')) return $off = false;
    $off = (bool) apache_setenv('no-gzip', '1');
    if ($off) apache_setenv('no-brotli', '1');
    return $off;
  }

  /** A REST request (known from parse_request on; at init this is false). */
  private static function is_rest() {
    return defined('REST_REQUEST') && REST_REQUEST;
  }

  /**
   * True when an output buffer other than PHP's own (output_buffering in
   * php.ini, which never changes the page) is open: one a plugin started
   * and may rewrite on flush (#738).
   */
  private static function outer_buffers() {
    $open = ob_get_status(true);
    if (!$open) return false;
    if (count($open) === 1 && ini_get('output_buffering') && !ini_get('output_handler')
      && isset($open[0]['name']) && $open[0]['name'] === 'default output handler') return false;
    return true;
  }

  public static function finish_response() {
    if (defined('WP_CLI') && WP_CLI) return;
    if (function_exists('fastcgi_finish_request')) { fastcgi_finish_request(); return; }
    if (function_exists('litespeed_finish_request')) { litespeed_finish_request(); return; }
    if (!self::$buffer_level || ob_get_level() < self::$buffer_level) return;
    // Buffers opened inside ours (by the theme or a plugin after init) are
    // flushed into ours first, so their changes to the page are kept and
    // counted (#738; before, their raw content was taken and their rewrite lost).
    while (ob_get_level() > self::$buffer_level) {
      if (!@ob_end_flush()) { self::$buffer_level = 0; return; } // phpcs:ignore WordPress.PHP.NoSilencedErrors.Discouraged -- a buffer that can't be removed: send the page the normal way.
    }
    $body = (string) ob_get_clean();
    self::$buffer_level = 0;
    if (!headers_sent()) {
      header('Connection: close');
      header('Content-Length: ' . strlen($body));
    }
    echo $body; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped -- the page WordPress already built, sent unchanged.
    while (ob_get_level() > 0) {
      if (!@ob_end_flush()) break; // phpcs:ignore WordPress.PHP.NoSilencedErrors.Discouraged
    }
    flush();
  }

  public static function run_after_response() {
    ignore_user_abort(true);
    if (function_exists('set_time_limit')) @set_time_limit(120); // phpcs:ignore WordPress.PHP.NoSilencedErrors.Discouraged -- may be disabled on the host.
    $jobs = self::$after;
    self::$after = [];
    self::$quick = true;
    foreach ($jobs as $cb) {
      try {
        call_user_func($cb);
      } catch (\Throwable $e) {
        // A failed check-in or report is retried later; never break the shutdown.
      }
    }
    self::$quick = false;
  }

  private static function timeout($normal) {
    return self::$quick ? self::QUICK_TIMEOUT : $normal;
  }

  // ─── Action-request API ───────────────────────────────────────────────

  private static function site_id() {
    // Pairing response doesn't currently carry siteId — but the bearer
    // token resolves to it server-side. We store it the first time we
    // see it in a response (inbox payloads include `siteId`).
    return (string) get_option('visibility_site_id', '');
  }

  private static function remember_site_id($id) {
    if (!empty($id) && $id !== self::site_id()) {
      update_option('visibility_site_id', (string) $id, false);
    }
  }

  /** Authenticated GET against the Visibility plugin API. */
  private static function api_get($path) {
    if (!self::is_paired()) {
      return new WP_Error('visibility_not_paired', __('Site is not paired.', 'agentic-seo-visibility'));
    }
    $resp = wp_remote_get(visibility_api_base_url() . $path, [
      'timeout' => self::timeout(15),
      'headers' => [
        'Authorization' => 'Bearer ' . self::site_token(),
        'Accept'        => 'application/json',
        'User-Agent'    => 'Visibility-WP-Plugin/' . VISIBILITY_PLUGIN_VERSION,
      ],
    ]);
    return self::unwrap($resp);
  }

  private static function api_post($path, $body) {
    if (!self::is_paired()) {
      return new WP_Error('visibility_not_paired', __('Site is not paired.', 'agentic-seo-visibility'));
    }
    $resp = wp_remote_post(visibility_api_base_url() . $path, [
      'timeout' => self::timeout(20),
      'headers' => [
        'Authorization'         => 'Bearer ' . self::site_token(),
        'Content-Type'          => 'application/json',
        'Accept'                => 'application/json',
        'User-Agent'            => 'Visibility-WP-Plugin/' . VISIBILITY_PLUGIN_VERSION,
        'X-Visibility-WP-User'  => self::current_wp_user_login(),
      ],
      'body' => wp_json_encode($body),
    ]);
    return self::unwrap($resp);
  }

  private static function unwrap($resp) {
    if (is_wp_error($resp)) {
      return $resp;
    }
    $status = wp_remote_retrieve_response_code($resp);
    $body   = json_decode(wp_remote_retrieve_body($resp), true);
    if ($status < 200 || $status >= 300) {
      $msg = isset($body['error']['message'])
        ? $body['error']['message']
        /* translators: %d is the HTTP status code returned by the Visibility API. */
        : sprintf(__('Visibility returned HTTP %d.', 'agentic-seo-visibility'), $status);
      return new WP_Error('visibility_api_error', $msg, ['status' => $status, 'body' => $body]);
    }
    return $body;
  }

  private static function current_wp_user_login() {
    if (!function_exists('wp_get_current_user')) {
      return '';
    }
    $user = wp_get_current_user();
    return $user && $user->ID > 0 ? (string) $user->user_login : '';
  }

  /** Fetch pending + auto-approved-unexecuted requests for this site. */
  public static function inbox($include_auto = false) {
    $site_id = self::site_id();
    if ($site_id === '') {
      // Cold start: refresh via heartbeat which returns siteId in the body.
      self::heartbeat();
      $site_id = self::site_id();
      if ($site_id === '') {
        return new WP_Error('visibility_no_site_id', __('Site identifier not available yet — try again shortly.', 'agentic-seo-visibility'));
      }
    }
    $path = '/api/wordpress/plugin/sites/' . rawurlencode($site_id) . '/inbox';
    if ($include_auto) {
      $path .= '?include=auto_approved_unexecuted';
    }
    return self::api_get($path);
  }

  /** Paginated history listing. */
  public static function history($status = 'any', $limit = 50) {
    $site_id = self::site_id();
    if ($site_id === '') {
      return [];
    }
    $path = '/api/wordpress/plugin/sites/' . rawurlencode($site_id) . '/history?status=' . rawurlencode($status) . '&limit=' . intval($limit);
    return self::api_get($path);
  }

  public static function approve($request_id, $note = null) {
    $site_id = self::site_id();
    return self::api_post(
      '/api/wordpress/plugin/sites/' . rawurlencode($site_id) . '/requests/' . rawurlencode($request_id) . '/approve',
      ['note' => $note]
    );
  }

  public static function reject($request_id, $note) {
    $site_id = self::site_id();
    return self::api_post(
      '/api/wordpress/plugin/sites/' . rawurlencode($site_id) . '/requests/' . rawurlencode($request_id) . '/reject',
      ['note' => $note]
    );
  }

  public static function report_execution($request_id, $ok, $result = null, $error_message = null) {
    $site_id = self::site_id();
    return self::api_post(
      '/api/wordpress/plugin/sites/' . rawurlencode($site_id) . '/requests/' . rawurlencode($request_id) . '/execution-result',
      // #590: an error message never carries an email address, phone number or IP to Visibility.
      ['ok' => (bool) $ok, 'result' => $result, 'errorMessage' => $error_message === null ? null : Visibility_Privacy::scrub($error_message)]
    );
  }

  /** Called by inbox/history responses — picks the siteId out and caches it. */
  public static function remember_site_id_from($row) {
    if (is_array($row) && !empty($row['siteId'])) {
      self::remember_site_id($row['siteId']);
    }
  }
}
