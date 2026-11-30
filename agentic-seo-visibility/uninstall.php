<?php
/**
 * Runs when the plugin is deleted from WP admin.
 *
 * Removes the connection key and every other `visibility_*` option, the
 * plugin's transients and its scheduled events. SEO fields saved on posts
 * (`_visibility_*` post meta) are kept unless the site opted in, because live
 * pages may rely on them: define VISIBILITY_UNINSTALL_DELETE_POST_META as true,
 * or set the option `visibility_uninstall_delete_postmeta` to '1'.
 *
 * On multisite, every site of the network is cleaned.
 */

if (!defined('WP_UNINSTALL_PLUGIN')) {
  exit;
}

function visibility_uninstall_site() {
  global $wpdb;

  $delete_postmeta = (defined('VISIBILITY_UNINSTALL_DELETE_POST_META') && VISIBILITY_UNINSTALL_DELETE_POST_META)
    || get_option('visibility_uninstall_delete_postmeta') === '1';

  foreach (['visibility_daily_heartbeat', 'visibility_pull_approved_requests', 'visibility_report_version'] as $hook) {
    wp_clear_scheduled_hook($hook);
  }

  // Options (incl. per-request records) and transients.
  $like = [
    $wpdb->esc_like('visibility_') . '%',
    $wpdb->esc_like('_transient_visibility_') . '%',
    $wpdb->esc_like('_transient_timeout_visibility_') . '%',
    $wpdb->esc_like('_site_transient_visibility_') . '%',
    $wpdb->esc_like('_site_transient_timeout_visibility_') . '%',
  ];
  foreach ($like as $pattern) {
    // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery, WordPress.DB.DirectDatabaseQuery.NoCaching -- uninstall: remove the plugin's own options, table and meta.
    $names = $wpdb->get_col($wpdb->prepare("SELECT option_name FROM {$wpdb->options} WHERE option_name LIKE %s", $pattern));
    foreach ((array) $names as $name) {
      delete_option($name);
    }
  }

  // Change snapshots (#291).
  // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery, WordPress.DB.DirectDatabaseQuery.NoCaching, WordPress.DB.DirectDatabaseQuery.SchemaChange -- uninstall: remove the plugin's own options, table and meta.
  $wpdb->query("DROP TABLE IF EXISTS {$wpdb->prefix}visibility_changes");

  if ($delete_postmeta) {
    // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery, WordPress.DB.DirectDatabaseQuery.NoCaching -- uninstall: remove the plugin's own options, table and meta.
    $wpdb->query($wpdb->prepare("DELETE FROM {$wpdb->postmeta} WHERE meta_key LIKE %s", $wpdb->esc_like('_visibility_') . '%'));
    // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery, WordPress.DB.DirectDatabaseQuery.NoCaching -- uninstall: remove the plugin's own options, table and meta.
    $wpdb->query($wpdb->prepare("DELETE FROM {$wpdb->termmeta} WHERE meta_key LIKE %s", $wpdb->esc_like('_visibility_') . '%'));
    wp_cache_flush();
  }
}

function visibility_uninstall_network() {
  global $wpdb;
  foreach (get_sites(['fields' => 'ids', 'number' => 0]) as $visibility_site_id) {
    switch_to_blog($visibility_site_id);
    visibility_uninstall_site();
    restore_current_blog();
  }
  // Network-wide copies, if any.
  // phpcs:ignore WordPress.DB.DirectDatabaseQuery.DirectQuery, WordPress.DB.DirectDatabaseQuery.NoCaching -- uninstall: find the plugin's own network options.
  $names = $wpdb->get_col($wpdb->prepare("SELECT meta_key FROM {$wpdb->sitemeta} WHERE meta_key LIKE %s", $wpdb->esc_like('visibility_') . '%'));
  foreach ((array) $names as $visibility_name) {
    delete_site_option($visibility_name);
  }
}

if (is_multisite()) {
  visibility_uninstall_network();
} else {
  visibility_uninstall_site();
}
// Who dismissed which "update available" notice (users are shared across a network).
delete_metadata('user', 0, 'visibility_update_dismissed', '', true);
