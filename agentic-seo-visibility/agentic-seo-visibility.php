<?php
/**
 * Plugin Name: Agentic SEO for Visibility
 * Plugin URI: https://visibility.so
 * Description: Connect your WordPress site to Visibility (https://app.visibility.so) so the AI agents in your Visibility project can read, draft and improve your content. Pair once with a short code. With "Ask me first" every publish and every change to a live page waits for your approval in Visibility; with "Just do it" it goes live at once.
 * Version: 2.1.3
 * Author: rankth
 * Author URI: https://visibility.so
 * License: GPL v2 or later
 * Text Domain: agentic-seo-visibility
 * Requires at least: 6.0
 * Requires PHP: 7.4
 */

if (!defined('ABSPATH')) {
  exit;
}

define('VISIBILITY_PLUGIN_VERSION', '2.1.3');
define('VISIBILITY_PLUGIN_FILE', __FILE__);
define('VISIBILITY_PLUGIN_DIR', plugin_dir_path(__FILE__));

// Server URL is filterable so we can point a staging plugin install at a
// non-prod backend without forking the code. Defaults to production. This must
// be the final address: WordPress's HTTP client can turn a POST into a GET when
// it follows a 301/302, so a redirecting base silently breaks pairing and
// result reports.
function visibility_api_base_url() {
  return untrailingslashit(apply_filters('visibility_api_base_url', 'https://app.visibility.so'));
}

require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-client.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-auth.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-limits.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-content.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-editor.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-changes.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-cache.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-author.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-fields.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-meta.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-builders.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-builder-elementor.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-builder-shortcodes.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-builder-beaver.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-builder-readers.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-languages.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-woocommerce.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-policy.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-links.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-settings.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-rest.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-executor.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-requests.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-seo.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-seo-theme.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-seo-custom.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-read.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-media.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-seo-head.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-schema.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-redirects.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-profile.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-faq.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-update-notice.php';
require_once VISIBILITY_PLUGIN_DIR . 'includes/class-visibility-privacy.php';

add_action('plugins_loaded', function () {
  new Visibility_Settings();
  new Visibility_REST();
  Visibility_Requests::init();
  // 413 / 429 with a Retry-After header (#565).
  Visibility_Limits::init();
  Visibility_Changes::init();
  // Emits SEO tags itself while no SEO plugin is installed; silent once one is.
  Visibility_SEO_Head::init();
  // Merges stored JSON-LD into the active SEO plugin's own schema graph.
  Visibility_Schema::init();
  // Redirect plugins and the built-in redirect store (#292).
  Visibility_Redirects::init();
  // The site profile is rebuilt when content, terms, the theme or plugins change (#471).
  Visibility_Profile::init();
  // "Update available — update now" in WP admin when wordpress.org has a newer version.
  if (is_admin()) Visibility_Update_Notice::init();
  // #589: suggested text for Settings › Privacy › Policy Guide.
  if (is_admin()) Visibility_Privacy::init();
  // #591: a deleted WordPress user (wp-admin, WP-CLI or REST) is no longer named in the plugin's settings.
  add_action('deleted_user', ['Visibility_Privacy', 'forget_user']);
  add_action('visibility_rollback_custom', ['Visibility_Media', 'rollback_custom'], 10, 3);
  add_action('visibility_rollback_custom', ['Visibility_Executor', 'rollback_custom'], 10, 3);
});

// Register the 5-minute schedule the action-request cron uses.
add_filter('cron_schedules', ['Visibility_Requests', 'register_5min_schedule']);

// Heartbeat: ping Visibility once a day so the dashboard can show a
// fresh "Last seen" timestamp + the installed plugin version. WP-Cron
// runs on page loads, so this is best-effort, not guaranteed.
function visibility_schedule_events() {
  if (!wp_next_scheduled('visibility_daily_heartbeat')) {
    wp_schedule_event(time() + 60, 'daily', 'visibility_daily_heartbeat');
  }
  Visibility_Requests::activate_cron();
}
register_activation_hook(__FILE__, function () {
  visibility_schedule_events();
  Visibility_Changes::install();
});
// A network-activated plugin runs the activation hook for the main site only,
// so every other site of the network got neither job (#570). Each site
// schedules its own on its first request (a cheap check of the cron option),
// and a new site of the network gets them when it is created.
add_action('init', function () {
  if (wp_installing()) return;
  visibility_schedule_events();
});
add_action('wp_initialize_site', function ($site) {
  if (!function_exists('is_plugin_active_for_network')) require_once ABSPATH . 'wp-admin/includes/plugin.php';
  if (!is_plugin_active_for_network(plugin_basename(VISIBILITY_PLUGIN_FILE))) return;
  switch_to_blog((int) $site->blog_id);
  visibility_schedule_events();
  restore_current_blog();
}, 200);
register_deactivation_hook(__FILE__, function ($network_wide = false) {
  // Every occurrence, not just the next one; on every site when it was network-wide.
  $sites = is_multisite() && $network_wide ? get_sites(['fields' => 'ids', 'number' => 0]) : [get_current_blog_id()];
  foreach ($sites as $id) {
    if (is_multisite()) switch_to_blog((int) $id);
    wp_clear_scheduled_hook('visibility_daily_heartbeat');
    wp_clear_scheduled_hook('visibility_report_version');
    wp_clear_scheduled_hook(Visibility_Requests::CRON_HOOK);
    if (is_multisite()) restore_current_blog();
  }
});
add_action('visibility_daily_heartbeat', function () {
  Visibility_Client::heartbeat();
});

// An in-place update doesn't run the activation hook, so Visibility only heard
// of the new version at the next daily heartbeat and kept saying "update the
// plugin". The first request on a new version tells it at once (#473).
//
// The check-in never holds up a visitor (#569): it runs after the page is
// sent, with a short timeout. Where the page can't be closed early (Apache
// mod_php with a cache or optimiser plugin's output buffer around ours, #738)
// it is handed to a one-off WP-Cron event instead, which WordPress runs in its
// own background request, and Visibility's next authenticated call to the site
// does it too (after its answer is sent), for hosts where WP-Cron's background
// request is blocked. The new version is only marked as reported once the
// check-in worked; a failed one is retried on a later request, at most once a
// minute (#564).
function visibility_report_version() {
  if (get_option('visibility_installed_version', '') === VISIBILITY_PLUGIN_VERSION) return;
  // One check-in at a time (a page, WP-Cron and Visibility's call can overlap):
  // add_option only succeeds for one process. A crashed run's lock expires.
  $lock = 'visibility_version_report_lock';
  $held = (int) get_option($lock, 0);
  if ($held && time() - $held < 30) return;
  if ($held) delete_option($lock);
  if (!add_option($lock, time(), '', 'no')) return;
  try {
    wp_cache_delete('visibility_installed_version', 'options');
    if (get_option('visibility_installed_version', '') === VISIBILITY_PLUGIN_VERSION) return;
    if (Visibility_Client::heartbeat() === true) {
      update_option('visibility_installed_version', VISIBILITY_PLUGIN_VERSION, false);
      delete_transient('visibility_version_report_try');
    }
  } finally {
    delete_option($lock);
  }
}
add_action('visibility_report_version', function () {
  Visibility_Client::$quick = true; // the same short timeout as after a page (#569)
  try { visibility_report_version(); } finally { Visibility_Client::$quick = false; }
});
/**
 * Visibility's own authenticated call (REST): report a new version not
 * reported yet, after the answer (a REST answer keeps the early close, #583).
 * Its own once-a-minute limit, so a visitor's try a moment earlier (which may
 * only have scheduled the WP-Cron event) doesn't hold it back.
 */
function visibility_report_version_on_call() {
  static $done = false;
  if ($done || get_option('visibility_installed_version', '') === VISIBILITY_PLUGIN_VERSION || !Visibility_Client::is_paired()) return;
  $done = true;
  if (get_transient('visibility_version_report_call')) return;
  set_transient('visibility_version_report_call', 1, MINUTE_IN_SECONDS);
  Visibility_Client::after_response('visibility_report_version');
}
add_action('init', function () {
  if (get_option('visibility_installed_version', '') === VISIBILITY_PLUGIN_VERSION) return;
  if (!Visibility_Client::is_paired()) {
    update_option('visibility_installed_version', VISIBILITY_PLUGIN_VERSION, false);
    return;
  }
  if (get_transient('visibility_version_report_try')) return;
  set_transient('visibility_version_report_try', 1, MINUTE_IN_SECONDS);
  if (Visibility_Client::finishes_early()) {
    Visibility_Client::after_response('visibility_report_version');
  } elseif (!wp_next_scheduled('visibility_report_version')) {
    wp_schedule_single_event(time(), 'visibility_report_version');
  }
});
