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

  /** The short disclosure, as safe HTML (shown before pairing and while connected). */
  public static function disclosure($paired) {
    $intro = $paired
      ? __('This site is connected to Visibility, an external service run by Doable Team.', 'agentic-seo-visibility')
      : __('Connecting sends this site to Visibility, an external service run by Doable Team.', 'agentic-seo-visibility');
    $items = [
      __('When you connect: the pairing code, this site\'s address and name, and the WordPress and plugin versions.', 'agentic-seo-visibility'),
      __('About once a day, and when you pause or check in: the plugin version and whether Visibility is paused on this site.', 'agentic-seo-visibility'),
      __('When your Visibility project\'s agents ask: your posts, pages and products (with their authors\' display names), categories and tags, image details, SEO fields, custom fields and the site\'s setup (theme, the plugins it works with, its own settings). Nothing is read unless asked.', 'agentic-seo-visibility'),
      __('After it makes a change someone approved in Visibility: whether it worked and what changed.', 'agentic-seo-visibility'),
    ];
    $list = '';
    foreach ($items as $i) $list .= '<li>' . esc_html($i) . '</li>';
    $why = esc_html__('Visibility uses it to show your site in your project, let its agents read your content, and carry out only the changes a person approves. It never reads passwords or visitors\' personal data.', 'agentic-seo-visibility');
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
      . '<p style="margin:0">' . esc_html__('Delete data in Visibility: delete the website (Settings › Website) or your account (Settings › Profile) in Visibility, or write to the address above.', 'agentic-seo-visibility') . '</p>';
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
      . $p(esc_html__('What is shared with Visibility: the website\'s address and name, its WordPress and plugin versions, and, when the website owner\'s Visibility project asks for it, the website\'s published and draft content (posts, pages, products, categories and tags, image details such as file names and alt text, and SEO settings) with the display names of their authors, and the result of changes the owner approved. The plugin does not send visitors\' personal data such as comments, orders, form entries or visitors\' IP addresses.', 'agentic-seo-visibility'))
      . $p(esc_html__('Why: so the website owner can review search improvements and content drafts in Visibility, and so the changes they approve are made on this website.', 'agentic-seo-visibility'))
      . $p(sprintf(
        /* translators: 1: link to Visibility's privacy policy, 2: contact email link. */
        esc_html__('Visibility\'s privacy policy, including who processes data for it and how long data is kept: %1$s. Requests to access, export or delete data held by Visibility: %2$s.', 'agentic-seo-visibility'),
        $policy, $contact
      ))
      . $p('<strong class="privacy-policy-tutorial">' . esc_html__('For the site owner (not policy text):', 'agentic-seo-visibility') . ' </strong>'
        . esc_html__('Disconnecting in Agentic SEO › Connection stops all traffic to Visibility and makes the site forget its key; deleting the plugin also removes its settings and change history from this site; data already in Visibility is deleted from Visibility (delete the website or your account there, or write to the address above). On a multisite network each site connects separately and shares only its own content.', 'agentic-seo-visibility'));
    wp_add_privacy_policy_content(__('Agentic SEO for Visibility', 'agentic-seo-visibility'), wp_kses_post($content));
  }
}
