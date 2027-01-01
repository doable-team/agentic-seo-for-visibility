<?php
/**
 * What this plugin shares with Visibility, said plainly (#589).
 *
 *  - disclosure(): the short text shown next to the pairing-code form and on
 *    the connected screen, with a link to Visibility's privacy policy.
 *  - suggest_policy_text(): WordPress's Privacy Policy Guide (Settings ›
 *    Privacy › Policy Guide) gets suggested text for the site's own privacy
 *    policy. WordPress only shows it as a suggestion; nothing is written into
 *    the site's policy page, so an owner's own text is never touched.
 *
 * Keep every sentence true to the code: the fields listed here are the ones
 * Visibility_Client sends (pair, heartbeat, inbox, execution-result,
 * disconnect) and the reads the REST routes answer. Change both together.
 */

if (!defined('ABSPATH')) {
  exit;
}

class Visibility_Privacy {

  /** Visibility's privacy policy for the app the plugin connects to. */
  const POLICY_URL = 'https://app.visibility.so/privacy';
  /** Where to ask for access, export or deletion (the policy's own contact). */
  const CONTACT = 'support@visibility.so';

  public static function init() {
    add_action('admin_init', [__CLASS__, 'suggest_policy_text']);
  }

  // ─── A deleted WordPress user (#591) ──────────────────────────────────
  //
  // The plugin holds no personal data about a WordPress user, so it registers no
  // personal-data exporter or eraser (Tools › Export / Erase Personal Data): it keeps
  // only user ids in two settings (who connected the site, the default author for new
  // content) and the version a user dismissed the update notice for (user meta, which
  // WordPress removes with the user). Its change history stores post snapshots of the
  // site's own content. When the user who connected the site is deleted, that setting is
  // cleared. A deleted default author is left as it is: it's only an id, and the settings page
  // uses it to tell the owner to pick a new default author ("no longer exists").

  public static function forget_user($user_id) {
    $user_id = (int) $user_id;
    if ($user_id > 0 && (int) get_option('visibility_paired_by', 0) === $user_id) delete_option('visibility_paired_by');
  }

  // ─── Minimum data (#590) ─────────────────────────────────────────────
  //
  // Routine SEO reads get only what SEO work needs (app DECISIONS #526):
  //  - A post setting (meta) keeps its key, type and label, but its value is
  //    sent only when the owner lets agents change that key (then it is needed
  //    for the before → after and for undo). SEO plugins' keys are read through
  //    `seo`; page builder data is only a size note.
  //  - A custom field (ACF, Meta Box, Pods…) is page content, so its value is
  //    sent, except when its key or its value looks like personal data (an
  //    email, phone, address, IP, birth date…) and the owner hasn't allowed it.
  //  - Allowed keys always carry their real value, so targeted edits, approval
  //    and undo work exactly as before.

  /** Words in a key that mark personal data. */
  const PERSONAL_WORDS = ['email', 'e_mail', 'mail_address', 'phone', 'mobile', 'telephone', 'whatsapp', 'address', 'street', 'postcode', 'postal', 'zip_code', 'zipcode', 'ip_address', 'user_ip', 'remote_addr', 'birth', 'dob', 'ssn', 'passport', 'national_id', 'tax_id', 'iban', 'card_number', 'billing', 'shipping', 'customer', 'first_name', 'last_name', 'full_name', 'user_login'];

  /** Sent instead of a withheld value. */
  const WITHHELD = '(not shared: agents may not change this)';
  const PERSONAL = '(not shared: personal data)';

  public static function personal_key($key) {
    $k = strtolower((string) $key);
    foreach (self::PERSONAL_WORDS as $w) if (strpos($k, $w) !== false) return true;
    return false;
  }

  /** A value that holds an email address, phone number or IP address (any depth). */
  public static function looks_personal($v) {
    if (is_array($v) || is_object($v)) {
      foreach ((array) $v as $x) if (self::looks_personal($x)) return true;
      return false;
    }
    if (!is_scalar($v)) return false;
    $s = (string) $v;
    return self::scrub($s) !== $s;
  }

  /**
   * #590 (4 Dec re-test): IPv6 in full or with "::" (hex groups joined by colons, not glued to a letter, digit or
   * colon). A match counts when it has "::" or five colons and two groups, so a time (12:30) or a CSS "::" is kept.
   */
  const IPV6 = '/(?<![0-9a-z:])(?:[0-9a-f]{0,4}:){2,7}[0-9a-f]{0,4}(?![0-9a-z:])/i';
  /** #927: an IPv4-mapped IPv6 address (::ffff:192.0.2.1), replaced whole before the IPv6 / IPv4 rules see its parts. */
  const IPV4_MAPPED = '/(?<![0-9a-z:])(?:[0-9a-f]{0,4}:){2,6}(?:\d{1,3}\.){3}\d{1,3}\b/i';
  /**
   * #590 (4 Dec re-test): a local phone number in digit groups (555-123-4567, (555) 123-4567, 07911 123456): 9-15
   * digits; three or more groups, or two when it starts with 0 or a bracketed area code. Never a date, a version, a
   * price or one plain number. The international form (+44 …) is the older pattern.
   */
  const LOCAL_PHONE = '/(?<![\w.+])(?:\(\d{2,5}\)[\s.-]?|\d{2,5}[\s.-])(?:\d{2,4}[\s.-]){0,3}\d{3,6}(?![\w.])/';

  private static function is_ipv6($m) {
    $groups = array_filter(explode(':', $m), 'strlen');
    return (strpos($m, '::') !== false || substr_count($m, ':') >= 5) && count($groups) >= 2 && !preg_match('/^\d{1,2}(:\d{2}){1,2}$/', $m);
  }

  private static function is_local_phone($m) {
    $digits = strlen(preg_replace('/\D/', '', $m));
    if ($digits < 9 || $digits > 15) return false;
    if (preg_match('#\d{4}[-./]\d{1,2}[-./]\d{1,2}|\d{1,2}[-./]\d{1,2}[-./]\d{4}#', $m)) return false; // a date
    $parts = array_values(array_filter(preg_split('/[\s.()-]+/', $m), 'strlen'));
    $groups = count($parts);
    // #927: a 10-digit mobile in two groups of five (98765 43210, India's usual way of writing one).
    $two_fives = $groups === 2 && strlen($parts[0]) === 5 && strlen($parts[1]) === 5 && preg_match('/^[6-9]/', $parts[0]);
    return $groups >= 3 || $m[0] === '(' || $m[0] === '0' || $two_fives;
  }

  /** Free text with email addresses, phone numbers and IPs (v4 and v6) replaced (error messages, samples). */
  public static function scrub($text) {
    $s = (string) $text;
    $s = preg_replace('/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i', '[email]', $s);
    $s = preg_replace(self::IPV4_MAPPED, '[ip]', $s);
    $s = preg_replace_callback(self::IPV6, function ($m) { return self::is_ipv6($m[0]) ? '[ip]' : $m[0]; }, $s);
    $s = preg_replace('/\b(?:\d{1,3}\.){3}\d{1,3}\b/', '[ip]', $s);
    $s = preg_replace('/(?:\+|\b00)\d[\d\s().-]{7,}\d/', '[phone]', $s);
    return preg_replace_callback(self::LOCAL_PHONE, function ($m) { return self::is_local_phone($m[0]) ? '[phone]' : $m[0]; }, $s);
  }

  /**
   * #590 (4 Dec re-test): whether the site profile may carry a sample of this meta key's value: a key the owner lets
   * agents change, a known SEO plugin key, or a key registered with show_in_rest. Never a key named for personal data.
   */
  public static function sample_allowed($key, $show_in_rest, $value = null) {
    if (self::personal_key($key)) return false;
    $allowed = Visibility_Policy::meta_allowed($key, true);
    // #927: the same rule as field_value() on the post read: a value that looks personal is dropped, not scrubbed
    // (the name and street around a scrubbed phone number would stay). Only a key the owner lets agents change keeps
    // a (scrubbed) sample, as the post read shows them its value.
    if (!$allowed && $value !== null && self::looks_personal($value)) return false;
    return $allowed || Visibility_Meta::is_seo_plugin($key) || $show_in_rest;
  }

  /** A post setting's value as sent: the value when agents may change it, else a note. */
  public static function meta_value($key, $allowed, $value) {
    if ($allowed) return $value;
    return (self::personal_key($key) || self::looks_personal($value)) ? self::PERSONAL : self::WITHHELD;
  }

  /** A custom field's value as sent: page content is kept; personal data only when agents may change it. */
  public static function field_value($key, $allowed, $value) {
    if ($allowed) return $value;
    return (self::personal_key($key) || self::looks_personal($value)) ? self::PERSONAL : $value;
  }

  /** The short disclosure, as safe HTML (shown before pairing and while connected). */
  public static function disclosure($paired) {
    $intro = $paired
      ? __('This site is connected to Visibility, an external service run by Doable Team.', 'agentic-seo-visibility')
      : __('Connecting sends this site to Visibility, an external service run by Doable Team.', 'agentic-seo-visibility');
    $items = [
      __('When you connect: the pairing code, this site\'s address and name, and the WordPress and plugin versions.', 'agentic-seo-visibility'),
      __('About once a day, and when you pause or check in: the plugin version and whether Visibility is paused on this site.', 'agentic-seo-visibility'),
      __('When your Visibility project\'s agents ask: your posts, pages and products (with their authors\' display names), categories and tags, image details, SEO fields, custom fields and the site\'s setup (theme, the plugins it works with, its own settings). Other post settings are listed by name only, with their values only when you let agents change them; anything that looks like personal data (an email, phone number, address or IP) in them is not shared. Emails, phone numbers and IP addresses in the captions and titles of images sent with a post are removed. Nothing is read unless asked.', 'agentic-seo-visibility'),
      __('After it makes a change for Visibility: whether it worked and what changed.', 'agentic-seo-visibility'),
    ];
    $list = '';
    foreach ($items as $i) $list .= '<li>' . esc_html($i) . '</li>';
    $why = esc_html__('Visibility uses it to show your site in your project, let its agents read your content, and carry out only the changes you allow (approved by you, or made at once if you chose "Just do it"). It never reads passwords or visitors\' personal data.', 'agentic-seo-visibility');
    $link = sprintf(
      /* translators: 1: link to Visibility's privacy policy, 2: contact email. */
      __('Read <a href="%1$s" target="_blank" rel="noopener">Visibility\'s privacy policy</a>. To ask for a copy or deletion of your data, write to %2$s.', 'agentic-seo-visibility'),
      esc_url(self::POLICY_URL),
      '<a href="mailto:' . esc_attr(self::CONTACT) . '">' . esc_html(self::CONTACT) . '</a>'
    );
    return '<p style="margin:0 0 6px"><strong>' . esc_html($intro) . '</strong> ' . esc_html__('What it shares:', 'agentic-seo-visibility') . '</p>'
      . '<ul style="list-style:disc;margin:0 0 8px 18px">' . $list . '</ul>'
      . '<p style="margin:0 0 6px">' . $why . '</p>'
      . '<p style="margin:0">' . wp_kses($link, ['a' => ['href' => [], 'target' => [], 'rel' => []]]) . '</p>';
  }

  /** Disconnect vs delete the plugin vs delete data in Visibility (connected screen). */
  public static function removal_note() {
    return '<p style="margin:0 0 6px">' . esc_html__('Disconnect: this site forgets its key and stops talking to Visibility; Visibility drops the site\'s connection to your project. What your project already has (drafts, reports, the record of approved changes) stays in Visibility.', 'agentic-seo-visibility') . '</p>'
      . '<p style="margin:0 0 6px">' . esc_html__('Delete the plugin: removes its key, settings and change history from this site. Disconnect first if you want Visibility to stop listing the site, too.', 'agentic-seo-visibility') . '</p>'
      . '<p style="margin:0">' . esc_html__('Delete data in Visibility: in Visibility, Settings › Integrations › Your WordPress data in Visibility downloads or erases what it keeps from this site (it disconnects the site first); deleting the website (Settings › Website) or your account (Settings › Profile), or writing to the address above, also deletes it.', 'agentic-seo-visibility') . '</p>';
  }

  /**
   * Suggested text for Settings › Privacy › Policy Guide (WordPress 4.9.6+).
   * On a network it is offered on each site where the plugin runs; each site
   * pairs on its own.
   */
  public static function suggest_policy_text() {
    if (!function_exists('wp_add_privacy_policy_content')) return;
    $p = function ($t) { return '<p>' . $t . '</p>'; };
    $policy = '<a href="' . esc_url(self::POLICY_URL) . '">' . esc_html(self::POLICY_URL) . '</a>';
    $contact = '<a href="mailto:' . esc_attr(self::CONTACT) . '">' . esc_html(self::CONTACT) . '</a>';
    $content =
      $p('<strong class="privacy-policy-tutorial">' . esc_html__('Suggested text:', 'agentic-seo-visibility') . ' </strong>'
        . esc_html__('This website uses Visibility, a service run by Doable Team, to help manage its search optimisation and content. The "Agentic SEO for Visibility" plugin connects this website to Visibility.', 'agentic-seo-visibility'))
      . $p(esc_html__('What is shared with Visibility: the website\'s address and name, its WordPress and plugin versions, and, when the website owner\'s Visibility project asks for it, the website\'s published and draft content (posts, pages, products, categories and tags, image details such as file names and alt text, and SEO settings) with the display names of their authors, and the result of changes the owner approved or allowed. Other post settings are shared only when the owner lets the service change them, and values that look like personal data (email addresses, phone numbers, addresses, IP addresses) in post settings, custom fields, image details and error messages are left out. The plugin does not send visitors\' personal data such as comments, orders, form entries or visitors\' IP addresses.', 'agentic-seo-visibility'))
      . $p(esc_html__('Why: so the website owner can review search improvements and content drafts in Visibility, and so the changes they approve or allow are made on this website.', 'agentic-seo-visibility'))
      . $p(sprintf(
        /* translators: 1: link to Visibility's privacy policy, 2: contact email link. */
        esc_html__('Visibility\'s privacy policy, including who processes data for it and how long data is kept: %1$s. Requests to access, export or delete data held by Visibility: %2$s.', 'agentic-seo-visibility'),
        $policy, $contact
      ))
      . $p('<strong class="privacy-policy-tutorial">' . esc_html__('For the site owner (not policy text):', 'agentic-seo-visibility') . ' </strong>'
        . esc_html__('Disconnecting in Agentic SEO › Connection stops all traffic to Visibility and makes the site forget its key; it does not delete what Visibility already has. To download or erase what Visibility keeps from this site, use Settings › Integrations › Your WordPress data in Visibility; deleting the website or your account there, or writing to the address above, also deletes it. Deleting the plugin removes its settings and change history from this site. On a multisite network each site connects separately and shares only its own content; disconnecting or erasing one site does not affect the others.', 'agentic-seo-visibility'));
    wp_add_privacy_policy_content(__('Agentic SEO for Visibility', 'agentic-seo-visibility'), wp_kses_post($content));
  }
}
