=== Agentic SEO for Visibility ===
Contributors: rankth
Tags: agentic seo, ai content, ai writer, content automation, seo
Requires at least: 6.0
Tested up to: 7.2
Requires PHP: 7.4
Stable tag: 2.1.3
License: GPLv2 or later
License URI: https://www.gnu.org/licenses/gpl-2.0.html

Pair WordPress with Visibility so AI agents can read, draft and improve your content. You choose whether live changes wait for your approval.

== Description ==

**Agentic SEO for Visibility** is the official WordPress plugin for [Visibility](https://visibility.so), a service that runs AI agents to audit websites, improve SEO and write content. Pair your site with your Visibility project in under a minute using a short code. No Application Passwords, no per-user API keys, and no copy-pasting drafts out of an AI tool.

= Why use this plugin =

* **No Application Password required.** Pairing exchanges a one-time short code for a shared site token, so the plugin and Visibility can talk without a WordPress user password ever leaving your site.
* **Built for agentic SEO workflows.** Visibility's agents can read your posts and pages (content, SEO fields, categories, tags, images), create drafts, and propose changes: SEO titles and descriptions, structured data, internal links, image alt text.
* **You decide what goes live.** Agents save new posts as drafts. Publishing, and every change to a page that is already live, goes through your Visibility project. With "Ask me first" (the default) each one raises an approval (Notifications, Approvals tab) showing what will change, and nothing goes live until someone approves it. With "Just do it" it goes live straight away without an approval, and is listed in Visibility's Activity. A change to a live page can be undone from Visibility either way.
* **The plugin enforces your switches too.** If publishing is turned off or Visibility is paused for this site, the plugin itself refuses the change, even if a request reaches it.
* **Works with your SEO plugin.** On sites with Yoast SEO, Rank Math, All in One SEO, SEOPress, The SEO Framework or Slim SEO, SEO fields are written into that plugin's own settings and structured data is added to its own schema output, so nothing is printed twice. Without one, the Genesis, Divi and Avada themes' own SEO fields are used. Without an SEO plugin, the plugin prints the meta description, Open Graph tags, canonical, robots and structured data itself.
* **Existing page content is kept intact.** When an agent edits one part of a page, embeds, forms and scripts elsewhere on the page are left exactly as they were.
* **Works on any WordPress 6.0+ install.** No special PHP extensions or server changes.
* **Open source (GPLv2).** Plugin source lives at [github.com/doable-team/agentic-seo-for-visibility](https://github.com/doable-team/agentic-seo-for-visibility).

= How it works =

1. In your Visibility project, open the WordPress connection and copy the short pairing code (for example `VIS-A7K9-XB`).
2. Install and activate this plugin, then open **Agentic SEO → Connection** and paste the code.
3. Your project and this site are paired. Agents can now read your content, make drafts and change pages; with "Ask me first" you approve each publish and live change in Visibility.

You can disconnect at any time from Agentic SEO → Connection, or from Visibility. A Visibility account at [app.visibility.so](https://app.visibility.so) is required. See the **External services** section below for the full list of network calls this plugin makes.

== Installation ==

1. Upload the `agentic-seo-visibility` folder to the `/wp-content/plugins/` directory, or install through the WordPress Plugins screen.
2. Activate the plugin through the **Plugins** menu.
3. Go to **Agentic SEO → Connection** and follow the pairing instructions.

== Screenshots ==

1. Agentic SEO → Connection, paired state, showing the connected company + project, last-seen heartbeat, and plugin version.

== Frequently Asked Questions ==

= Do I need to create an Application Password? =

No. Pairing produces a shared site token that the plugin uses. No WordPress user password is involved at any point, and you don't need to enable Application Passwords in your WP user profile.

= Does my site need https? =

Yes, to pair. The connection key travels with every request from Visibility, so the plugin only pairs a site whose address starts with https://. For a local test site you can allow http by adding `define('VISIBILITY_ALLOW_HTTP', true);` to wp-config.php.

= Can AI agents publish to WordPress automatically through this plugin? =

Only if you allow it. With "Ask me first" (the default in Visibility) an agent's request to publish a draft or change a live page appears in your Visibility project under Notifications, Approvals, and nothing happens until someone approves it. With "Just do it" agents publish and change live pages straight away, without an approval; every change is listed in Visibility's Activity, and a change to a live page can be undone there.

= Can I stop agents from publishing, or pause them? =

Yes. Publishing can be turned off and Visibility can be paused for a site from Visibility. The plugin stores both switches and checks them before every change, so it refuses a publish (or, when paused, any change) on its own.

= What can a Visibility AI agent do on my WordPress site? =

Through the plugin's REST surface (`/wp-json/visibility/v1/*`), agents can read your site's setup (WordPress version, SEO plugin, page builder, post types), list and read posts, pages and products with their SEO and custom fields, create drafts, change content, SEO fields and the custom fields you allow, add internal links, add and remove redirects, manage categories and tags, and upload images or fix their alt text. Every change can be rolled back. Nothing outside that: no theme or plugin files, no user accounts, no general WordPress settings.

= Will this plugin slow down my WordPress site? =

No. The plugin adds a small set of authenticated REST endpoints that only respond when called by Visibility, a daily heartbeat, and a check for approved changes every 5 minutes through WP-Cron. It adds no JavaScript or CSS to your public pages.

= Is this compatible with Yoast SEO, Rank Math, AIOSEO, or other SEO plugins? =

Yes. With Yoast SEO, Rank Math or All in One SEO, SEO titles, descriptions, canonical, robots and social fields are written into that plugin's own settings, and structured data is merged into its schema output. With SEOPress, The SEO Framework or Slim SEO the plugin stays out of your page head so tags are never duplicated. Without any SEO plugin, the plugin outputs the tags itself.

= Does this work with WordPress multisite? =

Yes. Each subsite pairs independently with its own Visibility project. Network-activate the plugin or activate it per subsite; the pairing flow runs at the subsite level.

= Can I use the same WordPress site with multiple Visibility projects? =

Each WordPress site pairs with one Visibility project at a time. Disconnect from Agentic SEO → Connection and re-pair when you need to move the site to a different project.

= What happens if the pairing code expires before I paste it? =

Pairing codes are valid for 10 minutes and are single-use. If yours times out, generate a new code in your Visibility project. The old code is discarded automatically.

= What data does this plugin send to Visibility? =

When you connect: the pairing code, your site's address and name, and the WordPress and plugin versions. About once a day (and when you pause, check in or update the plugin): the plugin version and whether Visibility is paused on the site. When your Visibility project's agents ask: your posts, pages and products with their authors' display names, categories and tags, image details, SEO fields, custom fields and the site's setup (theme, the plugins it works with, its own settings). Other post settings are listed by name only; their values are sent only for settings you let agents change. Values that look like personal data (an email, phone number, address or IP) in post settings, custom fields, image details and error messages are left out. After it carries out a change: whether it worked and what changed. It never sends passwords, comments, orders, form entries or visitors' data. The same list is shown on Agentic SEO → Connection before you enter a code, and WordPress's Privacy Policy Guide (Settings → Privacy) gets suggested text for your site's privacy policy. See the **External services** section below for every network call.

= What is the difference between disconnecting, deleting the plugin and deleting my data in Visibility? =

**Disconnect** (Agentic SEO → Connection, or in Visibility): the site forgets its key and stops talking to Visibility, and Visibility drops the site's connection to your project; anything still waiting for approval for this site is withdrawn and queued work for it stops. What your project already has (drafts, reports, the record of approved changes) stays in Visibility. If the site can't be reached when you disconnect in Visibility, disconnect it here too. **Deleting the plugin** removes its key, settings and change history from your site (see "How do I uninstall the plugin?"); disconnect first if you also want Visibility to stop listing the site. **Downloading or erasing data in Visibility**: in Visibility, Settings › Integrations › "Your WordPress data in Visibility" downloads a copy of what it keeps from this site (the connection, the changes it proposed or made with their before → after, their Activity, and what the agents read) or erases it (it disconnects the site first; a second request is safe and says nothing is left). Deleting the website (Settings › Website) or your account (Settings › Profile) in Visibility, or writing to support@visibility.so, also deletes it. Your site's own content and the SEO changes already made on it stay on your site.

= Does it work on a multisite network? =

Yes. Each site of the network connects on its own with its own pairing code and key, and only shares its own content. Disconnecting one site, or erasing its data in Visibility, doesn't affect the others; deleting the plugin from the network removes its settings from every site.

= Does the plugin add personal data exporters or erasers? =

No, because it holds no personal data about your WordPress users: only user ids in two settings (who connected the site and the default author for new content) and, per user, which update notice they dismissed. Its change history stores copies of your own posts as they were, for Undo. When the WordPress user who connected the site is deleted, the plugin stops naming them (a deleted default author is shown on the plugin's page so you can pick another). Data Visibility keeps on its servers is exported or erased in Visibility (see above).

= How do I uninstall the plugin? =

Deactivate it from the Plugins screen, then delete it. On deactivation the scheduled tasks are removed; on delete the plugin removes its connection key (`visibility_site_token`), every other `visibility_*` setting, its temporary data and its scheduled tasks. SEO fields it saved on your posts are kept, since your pages may rely on them (define `VISIBILITY_UNINSTALL_DELETE_POST_META` as true in wp-config.php to remove those too). Your data in Visibility is untouched; disconnect **before** deleting if you also want Visibility to forget this site.

= My site gets few visitors. Do approved changes wait for one? =

No. Visibility sends every approved change to your site and the plugin applies it straight away. As a backup the plugin also checks for approved changes every 5 minutes, and each time Visibility contacts your site it runs that check if it is late. WordPress's own scheduler (WP-Cron) only runs when someone visits, so on a very quiet site you can add a real cron job on your server that runs `wp cron event run --due-now` (or requests `wp-cron.php`) every 5 minutes. Agentic SEO, Connection shows when the last check ran.

= What WordPress and PHP versions does it require? =

WordPress 6.0 or newer and PHP 7.4 or newer. Tested up to WordPress 7.2.

== External services ==

This plugin connects your WordPress site to **Visibility**, an external service at https://app.visibility.so. A Visibility account is required. The plugin makes the following outbound HTTPS requests from your site:

1. **POST https://app.visibility.so/api/wordpress/plugin/pair**: sent once when you submit a pairing code on the Agentic SEO → Connection screen. Body includes the pairing code, your site URL, site name, WordPress version, and the installed plugin version. The response contains a shared site token plus the connected company and project IDs and names so the plugin can display them.

2. **POST https://app.visibility.so/api/wordpress/plugin/heartbeat**: sent about once a day from WP-Cron while the plugin is paired, and also when you press Pause or Check in now, and on the first request after the plugin is updated. Body: `pluginVersion`, `paused` (true/false) and `pausedBy` (`wordpress`, `visibility` or empty); the shared site token is sent in the `Authorization: Bearer` header. Used to refresh the "Last seen" timestamp and pick up renames and the publishing/pause switches.

3. **GET https://app.visibility.so/api/wordpress/plugin/sites/{site}/inbox**: sent every 5 minutes from WP-Cron while paired (and at the end of a request from Visibility when that check is late), with the site token, to pick up changes waiting to be made (approved in Visibility, or allowed at once with "Just do it").

4. **POST https://app.visibility.so/api/wordpress/plugin/sites/{site}/requests/{request}/execution-result**: sent after the plugin carries out a change, with the site token. Body is whether it worked, its result (for example the post ID and link) or the error message.

POST calls to Visibility (the execution result above) also carry an `X-Visibility-WP-User` header with the WordPress username of the logged-in user when there is one; when the plugin reports from a background task or a call from Visibility, nobody is logged in and the header is empty.

5. **POST https://app.visibility.so/api/wordpress/plugin/disconnect**: sent when you click Disconnect on the Agentic SEO → Connection screen, with the site token. Tells Visibility to remove your site from the project. Local cleanup proceeds even if Visibility is unreachable.

Inbound requests from Visibility, authenticated with the shared site token (and signed with it, with a timestamp and a one-time number, so a copied request cannot be replayed), reach the plugin at `/wp-json/visibility/v1/*`. Your Visibility project's agents use them to read your posts, pages and products (content, status, links, SEO fields, custom fields, image details, and the author's display name), categories and tags, the site's setup (WordPress, PHP and plugin versions, theme, the SEO, cache, page-builder and language plugins it works with, post counts, timezone, the default author's display name) and the plugin's own change history, and to carry out changes someone approved. No content leaves your site on its own; it only travels when the Visibility project this site is paired to asks for it. Visitors' data (comments, orders, form entries, IP addresses) is never read or sent. Only what each job needs is returned: a page read without `include=meta` has no list of post settings, a post setting's value is sent only when the site owner lets agents change it, an image inside a page comes without its description or source address, and email addresses, phone numbers and IPs are removed from setting samples and error messages.

Service: Visibility, run by Doable Team. Service URL: https://app.visibility.so
Privacy policy: https://app.visibility.so/privacy (requests to access, export or delete data: support@visibility.so)
Suggested text for your own privacy policy is in Settings → Privacy → Policy Guide once the plugin is active.

== Changelog ==

= 2.1.3 =
* **WordPress 7.2.** Tested with WordPress 7.2. On 7.2, text that mentions a tag
  such as <title>, <style>, <textarea> or <script> as a word no longer loses
  everything after it when Visibility saves it; the tag-like word is removed and
  the rest is kept, as before. Real scripts are still removed.
* **Undo, newest first.** Undoing two or more changes to the same page,
  newest first, now works: Visibility's own Undo of a later change (also a
  bulk alt text change) no longer counts as an edit on the site. An edit made on the site in between still
  stops the Undo, so nothing newer is lost.
* **Plain wording on approvals.** The plugin's description and its privacy
  texts no longer say a person approves every change: with "Just do it" in
  Visibility, changes go live without an approval.
* **Image details stay private everywhere.** An image's title, caption and
  description now have email addresses, phone numbers and IP addresses left
  out in every image record sent to Visibility, including the list of images
  without alt text, not only the summary sent with a post. Undo still puts
  back the real values.
* **Hosts with output compression.** When PHP output compression is on (some
  shared hosts turn it on), a late catch-up no longer runs inside a request
  from Visibility; WordPress's own scheduler or the next normal request does
  it, so Visibility gets its answer at once. On Apache with mod_deflate
  compressing JSON (a common speed setting), the answer that needs to close
  early is sent uncompressed so the work still runs after it.
* **Category and tag descriptions keep their formatting.** A description sent
  with a new category or tag keeps basic HTML (headings, bold, links, lists),
  the same as when an existing one is changed.
* **Bulk alt text and page edits at the same time.** Updating the alt text of
  many images now rewrites each page under the same page lock as other edits,
  from the page as it is at that moment, so an edit made meanwhile is never
  lost. Each page's modified time also moves on, so a change based on the
  page as it was before is refused instead of removing the new alt text; a
  page that was busy is reported and no longer counted as updated.
* **Block checks after saving.** The check now reports a code block whose
  <code> has a class (such as language-js), and table blocks with align="…" on
  a cell, rows outside <tbody>, or a <caption>, which the block editor marks
  invalid. A quote written as <blockquote><p>…</p></blockquote>, which the
  editor still accepts, is no longer reported.
* **Your data in Visibility.** The plugin's page and the suggested privacy
  text now say where to download or erase what Visibility keeps from this site
  (in Visibility, Settings › Integrations), and that disconnecting alone keeps
  it. When the WordPress user who connected the site is deleted, the plugin
  stops naming them.
* **Only what each job needs.** When Visibility reads a page, other post
  settings are listed by name and their values are only shared when you let
  agents change them; anything that looks like personal data (an email, phone
  number, address or IP) in settings, custom fields, image details and error
  messages is left out. The full list of post settings is only read when an
  agent asks for it. Changes you allow, approvals and Undo work as before.
  The site profile names your post settings but only shares a sample value
  for settings you let agents change, SEO plugin settings and settings
  registered for the editor, and never one that looks like personal data
  unless you let agents change that setting; IPv6 addresses (also written
  like ::ffff:192.0.2.1) and local phone numbers (also two groups of five
  digits) are removed from error messages too. Emails, phone numbers and IP
  addresses are removed from the captions and titles of images sent with a
  post.
* **What is shared, before you connect.** Agentic SEO → Connection now says
  plainly what the plugin shares with Visibility and why, with a link to
  Visibility's privacy policy, before you enter a pairing code and while the
  site is connected; the connected screen also explains the difference
  between disconnecting, deleting the plugin and deleting your data in
  Visibility. WordPress's Privacy Policy Guide (Settings → Privacy) gets
  suggested text for your site's privacy policy; your own policy text is
  left as it is.
* **Headings in the check after saving.** A heading block whose tag doesn't
  match its level (for example an <h2> in a block set to level 3, or an <h3>
  in a block with no level, which means level 2) is now reported, because the
  block editor marks it as broken. Headings written correctly pass as before.
* **First page after an update, with a cache or optimiser plugin.** On
  Apache, the first page a visitor opened after an update could arrive cut
  off (when another plugin adds to the page, for example scripts moved to the
  end) or take about 3 seconds (LiteSpeed Cache), while the plugin told
  Visibility about the new version. The page is now always sent complete and
  at once; when another plugin rewrites the page, telling Visibility happens
  in the background (WordPress's scheduled tasks, or Visibility's next call).

= 2.1.2 =
* **Changes sent at the same moment.** When Visibility sends two changes to
  the same page at once, only the first is saved and the other is told the
  page changed, instead of both being reported as done while one was lost.
  Undoing the same change twice at once now undoes it only once.
* **Faster page loads after an update.** Telling Visibility about a new
  version, and catching up on missed approvals, now happen after the page is
  sent, so a slow connection to Visibility never keeps a visitor waiting.
  The new version is only marked as reported once Visibility got it, and the
  catch-up reports a few results at a time.
* **Multisite.** Every site of a network now gets the daily check-in and the
  5-minute job for missed approvals, not only the main site.
* **Scheduled posts stay scheduled.** A post scheduled for a later date is no
  longer published straight away; if WordPress does not keep it scheduled,
  Visibility is told instead of hearing "done".
* **No silent failures.** Listing trashed posts shows the trash, an unknown
  status is refused, a language on a site without a language plugin is
  refused instead of dropped, and category or tag ids that don't exist are
  reported back.
* **Redirects on a site in a folder.** The home page, login, admin and REST
  addresses can't be redirected on a site that lives in a folder such as
  /blog/, and badly written addresses are refused.
* **Safer connection.** Pairing needs https (a local test site can allow http
  with VISIBILITY_ALLOW_HTTP in wp-config.php), new connections only accept
  signed requests, and very large requests or too many requests a minute get
  a clear "too large" or "too many requests" answer. Connected sites keep
  working as before.
* **Disconnect from Visibility.** When you disconnect the site in Visibility,
  this plugin's page now says it is no longer connected.
* **FAQ and How-to blocks.** Agents can add your site's own FAQ or How-to block
  (Rank Math, Yoast or the WordPress Details block), built so the block editor
  accepts it, instead of writing the block by hand.
* **Better checks after saving.** The plugin tells Visibility when a saved
  page has blocks the editor would mark as broken: a page-head tag written in
  the text, HTML that isn't closed, a FAQ block whose parts disagree, and
  images, lists, quotes or code blocks written in a way the editor rejects.
  Plain HTML is no longer added outside the blocks of a block page.
* **Clearer message** when an agent tries to add a new custom field that you
  haven't named in your list.
* **Clearer plugin page.** The pairing steps and the link to change what
  agents may do name the right place in Visibility (Settings › Integrations),
  and "Any post setting" is shown when it is on instead of "none".

= 2.1.1 =
* **Update notice.** When a newer version of this plugin is available,
  WordPress admin says "Update available — update now to avoid errors." with
  an Update now button that starts the update straight away. You can dismiss
  it until the next version; it always shows on the plugin's own page, and
  only to people who can update plugins.
* **Visibility hears about an update at once.** After you update the plugin,
  the next page load tells Visibility the new version, so agents stop saying
  "update the plugin" straight away instead of the next day.
* **Check in now.** A new button on the plugin's page next to Pause sends your
  site's state to Visibility and takes the latest settings from it, and the
  page shows when Visibility last sent what agents may do.
* **Categories and tags.** Agents can add or remove categories and tags on an
  existing post, page or product, and create a new category or tag, each
  after your approval and with undo. Both need "Edit meta tags" switched on,
  and locked pages are left alone. A new category or tag is undone by deleting
  it, only while no post uses it.
* **Site profile.** The plugin can share how your site is built: the blocks
  your posts use (with a short sample of each), your categories and tags,
  the names of the post settings in use (a sample of the value only for
  settings you let agents change, SEO plugin settings and settings registered
  for the editor), a few site settings such as the permalink
  structure, and how your recent posts are laid out. Agents use it to write
  new posts the same way. It never includes drafts, users or passwords, and
  you can turn it off on the plugin's page.
* **Undo can't put a page live while publishing is off.** Undoing an
  "unpublish" is now refused while you have publishing turned off.
* **Locked pages can't be redirected away.** When you lock a page, an agent
  can no longer add a redirect from its address (or from an old address that
  still leads to it), and can't delete a redirect that keeps an old address
  of a locked page working. Redirects for other addresses work as before.

= 2.1.0 =
* **Agents can see all of a page's custom data.** Reading a page now lists
  every meta value stored with it, not only the registered ones, so an agent
  can tell what your plugins keep there. Passwords, keys, tokens and similar
  secrets are never shown, page builder data is shown only as its size, and
  long values are shortened.
* **Changing that data needs your permission.** An agent can change a
  page's meta value only when you allow that exact field in Visibility, or
  turn on "any custom data" for the site (off unless you turn it on). Secrets,
  SEO plugin fields and page builder data are never changed this way, values
  are checked against the type the field was registered with, and every
  change can be rolled back like the others.
* **Your own SEO plugin is used, even one Visibility doesn't know.** When a
  plugin keeps SEO title, description, keywords, canonical and robots as
  registered post meta under one prefix, Visibility writes its SEO changes
  into those fields and leaves the tags to that plugin, so nothing is printed
  twice.
* **Check that a page is properly in blocks.** Reading a page's blocks now
  also says how many parts sit outside any block and points out block types
  that are not installed or block markup that does not close.

= 2.0.1 =
* Changing a category's or tag's name, address or description now needs
  "Edit existing content" turned on, not "Edit meta tags".

= 2.0.0 =
Everything since 0.9.1, in one release.

* **Agents read a page before they change it.** Posts, pages, other content
  types and WooCommerce products can be listed and read with their SEO
  fields (as stored and as the page shows them), custom fields, page builder
  layout, images and categories, so every approval in Visibility shows
  before and after. Visibility can also ask what the site has: SEO plugin,
  page builder, caches, languages, redirects and your switches.
* **Change one part of a page.** A single heading, paragraph, link or image
  alt text can be changed on Gutenberg, classic, Elementor, Divi 4, WPBakery
  and Beaver Builder pages, keeping every other part and setting exactly as
  it was. Pages built with Bricks, Oxygen or Breakdance are read only; their
  SEO, custom fields and image alt text can still be changed.
* **SEO fields land where your site reads them.** Yoast SEO, Rank Math, All
  in One SEO, SEOPress, The SEO Framework and Slim SEO get title,
  description, canonical, robots and social fields (and category SEO where
  they have it), and structured data joins their own schema once. Without
  an SEO plugin, the Genesis, Divi and Avada themes' own SEO fields are
  used, else the plugin prints the tags itself, never twice.
* **Undo any change.** Every change is saved first and can be rolled back
  from Visibility or from Agentic SEO › Activity. If someone edited the page
  after the change, rollback is refused so their work is never lost.
* **Redirects.** Agents can list, add and remove redirects in Redirection
  (in a group you choose, a "Visibility" group by default), Rank Math, Safe
  Redirect Manager, Yoast SEO Premium, All in One SEO Pro or SEOPress Pro,
  or in the plugin's own list when you have none. A redirect that would
  loop or that already exists is refused. When the address of a published
  page changes, the old address redirects to the new one automatically, and
  undoing the change removes that redirect again.
* **Alt text in bulk.** Visibility lists the images that have no alt text
  and can fix up to 50 at once, in the media library and inside the pages
  that show them. The whole batch can be undone in one step.
* **Custom fields** from Advanced Custom Fields, Meta Box, Pods, JetEngine,
  Carbon Fields and registered post meta can be read, and changed only when
  you allow each field in Visibility. Astra, GeneratePress, Kadence and
  OceanWP page options too.
* **WooCommerce:** product names, descriptions, address, image alt text and
  SEO, and product category text and SEO. Prices, stock, SKU, tax, shipping
  and variations are never changed.
* **Languages:** on Polylang and WPML sites agents must say which language
  they edit, translations are never touched, and drafts can be created as a
  translation. On TranslatePress sites only the main language is changed;
  translations stay in TranslatePress.
* **The live page shows the change at once.** The changed page's cache is
  cleared (never the whole site) on WP Super Cache, W3 Total Cache,
  LiteSpeed Cache, WP Fastest Cache, SiteGround, Cloudflare, WP Rocket,
  Kinsta and WP Engine.
* **Quiet sites don't wait.** Approved changes are applied as soon as
  Visibility sends them. The 5-minute backup check also runs whenever
  Visibility contacts the site, so a site with no visitors never waits for
  one. Agentic SEO › Connection shows when it last ran.
* **Stronger connection.** Requests from Visibility are signed and can't be
  replayed, Visibility can rotate the connection key, and you can require
  signed requests under Agentic SEO › Connection.
* **You stay in control.** The plugin enforces the controls you set in
  Visibility (allowed actions, content types, locked pages, allowed fields)
  and has a Pause all button. New content gets the author you choose.
* Fixed: on All in One SEO sites titles and descriptions never reached the
  page; structured data was dropped next to the big SEO plugins; editing a
  page removed embeds, forms and scripts elsewhere on it; an approved change
  could run twice; "Add internal links" reported success without adding any.
* Deleting the plugin removes its connection key, settings and scheduled
  tasks. Still needs only WordPress 6.0 and PHP 7.4.

= 0.12.0 =
* **WooCommerce:** agents can read products and product categories and
  change a product's name, long and short description and address, its
  image alt text and its SEO fields, and a product category's name,
  description and SEO. Changes are saved through WooCommerce itself. Prices,
  stock, SKU, tax, shipping and variations are never changed: any request
  that touches them is refused before anything is written.
* **WPML:** every page reports its language and its translations, agents
  must say which language they are editing, editing a page never touches its
  translations, and new drafts can be created in a language and linked to
  the page they translate (also for WooCommerce products with WooCommerce
  Multilingual). If WPML doesn't offer what the plugin needs, languages are
  shown read-only instead of guessed.
* **Divi:** text, headings, blurb and button text, button links and image
  alt text in Divi 4 modules can be changed on their own; every other module
  and every design setting stays exactly as it was, and the page still opens
  in the Divi Builder.
* **WPBakery:** text blocks, custom headings, buttons, links and image alt
  text can be changed the same way.
* **JetEngine:** meta box fields (text, textarea, rich text, number, select,
  radio, switcher, image) can be read and, when allowed, changed.
* **WP Rocket, Kinsta and WP Engine:** the changed page's cache is cleared
  on these too, and only reported as cleared when the purge really ran.

= 0.11.0 =
* **Change one part of a page.** Agents can now change a single heading,
  paragraph, image alt text or link on Gutenberg and classic pages (and
  insert, replace or remove a block) without touching the rest: every other
  byte of the page stays as it was, shortcodes stay as text, and the result
  shows the part before and after. On block themes the page also says which
  template renders it, so agents know the header and footer are not in the
  page. A published page's address is only changed when a redirect plugin
  can send the old address to the new one.
* **Undo any change.** Before every change Visibility makes, the plugin saves
  the page, its SEO fields, custom fields and categories. Each change can be
  rolled back with one click, from Visibility or from Agentic SEO › Activity
  in WordPress. If someone edited the page after the change, rollback is
  refused so their work is never lost.
* **The live page shows the change at once.** After every change the plugin
  clears the cache of that one page (never the whole site) and the result
  says which cache was cleared.
* **Content from Visibility has an author.** New posts and pages are
  published under the admin who connected the site (or the first
  administrator). Pick someone else under Agentic SEO › Connection. Editing
  existing content never changes its author.
* **The plugin enforces what you allow in Visibility.** The owner's
  controls from Visibility (which actions agents may take, which content
  types, and locked pages agents must never touch) are kept by the plugin
  and every change outside them is refused, even one sent straight to the
  site. Agentic SEO › Connection shows them and has a **Pause all** button
  that stops every change at once and tells Visibility immediately.
* **Custom fields.** Agents can read a page's custom fields, and change the
  ones you allow in Visibility, by name and checked by type. Fields outside
  your list, and anything that looks like a password, token or plugin
  internals, are always refused.
* **SEOPress:** title, description, focus keyword, canonical, noindex,
  nofollow, primary category, Facebook and Twitter fields, and category/tag
  SEO are written into SEOPress. Structured data joins SEOPress's own graph.
* **The SEO Framework:** title, description, canonical, noindex, nofollow,
  Open Graph and Twitter fields, and category/tag SEO are written through The
  SEO Framework's own settings. Structured data joins its schema graph.
* **Slim SEO:** title, description, canonical, noindex and social images, for
  posts, pages, categories and tags. Fields Slim SEO has no place for are
  reported back instead of being dropped.
* **Spectra, Kadence Blocks and GenerateBlocks:** headings, descriptions and
  image alt text inside their blocks can be changed on their own; every
  block setting stays.
* **Elementor pages:** headings, text, buttons and image alt text in
  Elementor widgets can be changed. Changes are saved through Elementor
  itself, so its styles are rebuilt and the page still opens in Elementor.
* **Advanced Custom Fields (free and Pro):** text, textarea, rich text, URL,
  email, image, number, select, true/false and group fields (plus repeater
  rows on ACF Pro) can be read and, when allowed, changed by field key.
* **Meta Box:** text, textarea, rich text, URL, email, number, select,
  radio, checkbox, switch and image fields, read and changed through Meta
  Box's own functions when allowed.
* **Pods:** text, paragraph, rich text, website, email, phone, number,
  currency, yes/no, simple list and image fields on the post types Pods
  extends, read and changed through Pods itself when allowed.
* **Theme page options:** Astra, GeneratePress, Kadence and OceanWP
  per-page options (layouts, hiding the title, breadcrumbs, header or
  footer, transparent and sticky header) are listed for agents and can only
  be changed once you allow them.
* **WP Super Cache, W3 Total Cache, LiteSpeed Cache, WP Fastest Cache and
  SiteGround Speed Optimizer:** the changed page's cache is cleared after
  every change.
* **Cloudflare:** when the Cloudflare plugin is connected (including APO),
  the changed page is purged from Cloudflare too, through the plugin's own
  connection.
* **Polylang:** every page reports its language and its translations.
  Agents must say which language they are editing, so they never change the
  wrong one, and editing a page never touches its translations. New drafts
  can be created in a language and linked to the page they translate.

= 0.10.0 =
* **Agents can read a page before they change it.** The plugin now returns a
  post or page with its SEO fields (as stored and as the page shows them),
  editor, page builder, block structure, images and categories, so every
  approval in Visibility can show before and after. Pages and other public
  content types can be listed and read too.
* **New: what this site has.** Visibility can ask which SEO plugin, page
  builder, cache and language plugins the site uses, which content types it
  has, and whether publishing is on, so agents only offer what works here.
* **SEO fields land where your SEO plugin reads them.** Yoast SEO, Rank Math
  and All in One SEO now get title, description, focus keyphrase, canonical,
  noindex/nofollow, Open Graph and Twitter fields, primary category and
  cornerstone, plus category and tag SEO (Yoast, Rank Math). Each change is
  read back, fields a plugin cannot take are reported instead of skipped,
  and Yoast changes show without re-saving the post.
* Fixed: on All in One SEO sites new titles and descriptions were saved
  where All in One SEO never reads them, so nothing changed on the page.
* Fixed: structured data was dropped on Yoast, Rank Math and All in One SEO
  sites. It is now added to the SEO plugin's own schema, once.
* Fixed: editing part of an existing page removed YouTube embeds, forms,
  scripts and similar code elsewhere on the page.
* Fixed: an approved change could run twice (for example two drafts) when
  reporting the result to Visibility failed. Each approved change now runs
  exactly once.
* Fixed: "Add internal links" never added a link but reported success. Links
  are now added in the text only, never inside headings, existing links or
  code, and the action says when nothing could be linked.
* The plugin itself now refuses publishing when it is turned off for the
  site, and every change while Visibility is paused for the site.
* A change is refused if the page was edited after the agent read it.
* Images are copied into the media library with alt text, title, caption and
  a readable file name, attached to their post, and uploaded only once.
* On sites with SEOPress, The SEO Framework or Slim SEO the plugin no longer
  prints its own SEO tags next to theirs. Without an SEO plugin it now also
  prints the SEO title, Twitter tags and category/tag SEO.
* Deleting the plugin removes its connection key, settings and scheduled
  tasks.
* Talks to app.visibility.so directly instead of through a redirect.

= 0.9.1 =
* Fixed the Connection screen layout. WordPress moves admin notices to sit
  directly after the first heading unless the page marks where the header
  ends, and ours sits in a flex row -- so the notice landed beside the logo
  and squeezed the title into a narrow column. 0.9.0 made this permanent by
  always showing a notice; it is now placed correctly.

= 0.9.0 =
* **SEO tags now work without an SEO plugin.** WordPress itself has no meta
  description and no Open Graph tags, so on a site without Yoast, Rank Math or
  All in One SEO the SEO fields written for a post previously had nowhere to go
  -- the plugin refused the action outright. It now stores them and outputs
  them itself: meta description, Open Graph, canonical, robots and structured
  data.
* Install an SEO plugin at any time and Visibility hands the tags straight over
  -- it stops emitting its own so nothing is ever duplicated, and nothing you
  have already written is lost.
* The Connection screen now tells you which of the two is happening, instead of
  leaving you to guess whether your SEO fields do anything.
* Fixed: structured data (JSON-LD) written for a post was stored but never
  rendered on the page. It is now output.

= 0.8.0 =
* Removed the **Approvals** and **Activity** screens from WP admin.
  Requests are reviewed and decided in your Visibility project under
  Inbox -- Approvals, which is now the single place a publish is ever
  approved. Nothing else changes: the plugin still executes approved
  actions, and the Connection screen is unchanged.
* Fixed: the plugin's list endpoint now honours `status=any` instead of
  silently narrowing the results to published posts, so drafts are
  visible to Visibility again.

= 0.7.5 =
* Polished the top-level **Agentic SEO** menu icon (now a globe) and
  updated the in-readme setup steps to point at the new
  Agentic SEO → Connection location.

= 0.7.3 =
* All plugin screens now live under a single top-level **Agentic SEO**
  menu in the sidebar (its own icon), with three clearly-labelled
  sub-items: **Connection**, **Approvals** (with a pending-count
  badge), and **Activity**. Previously these were three lookalike
  entries buried under Settings.
* Coding-standards pass for the WordPress.org review: added a
  translators comment to a placeholder string and made the AJAX nonce
  verification visible to static analysis (the nonce was always
  checked — this just satisfies the scanner).

= 0.7.2 =
* Fixed: Text domain now matches the plugin slug (`agentic-seo-visibility`)
  so translations load correctly and the WordPress.org plugin scanner
  passes. The plugin's display name is unchanged.
* Bumped "Tested up to" to WordPress 7.0.

= 0.7.1 =
* Added: Real-time event-receiver endpoints under
  `/wp-json/visibility/v1/events/*`. The Visibility server pushes
  approved actions straight here (with their full payload), so
  changes show up in WordPress within seconds of approval instead
  of waiting on the 5-minute WP-Cron tick.
  * `events/action-approved` -- executes a single approved action.
  * `events/drain-inbox` -- bulk catch-up.
  * `events/site-config-changed` -- mirrors the allow_publish /
    disabled flags so admin banners stay accurate without polling.

= 0.7.0 =
* Added: Approval inbox for every AI write action. Two new submenu
  pages appear under Settings -- Approvals (pending) and Activity
  (history). Every post, page, media upload, taxonomy edit, SEO
  metadata change, or redirect that the Visibility AI requests now
  shows up as a card you review and approve (or reject with a note
  the AI sees in its next run).
* Added: Auto-approval rules so trusted action types (e.g. drafts,
  alt-text edits) can flow through automatically with optional time
  and usage limits. High-risk actions never auto-approve unless you
  explicitly opt in with a separate checkbox.
* Added: Background cron (every 5 minutes) that executes
  auto-approved actions even when no admin is logged in.
* Tightened: Action payloads are validated server-side against a
  canonical action-type registry and a hard deny list (plugin/theme
  ops, user changes, permalink structure, custom CSS, arbitrary
  options/queries) so no AI request can bypass the approval gate.
* Removed: Application Password connection mode. Plugin pairing is
  now the only supported transport. Existing app-password sites
  must be re-paired with the plugin.

= 0.6.3 =
* Split the `Plugin URI` and `Author URI` headers — they were both
  pointing at the same Visibility app address, which the WordPress.org
  Plugin Checker flags (the two URIs must describe different things:
  the plugin product vs. the publisher). Plugin URI stays at the
  product page; Author URI now points at the publisher site at
  `https://visibility.so`.

= 0.6.2 =
* Trim the short description from 196 to 131 characters so the WordPress.org
  Plugin Checker stops flagging it for truncation in plugin-directory cards.
* Rewrite the long description for clarity, with a "Why use this plugin"
  bullet list and a tighter "How it works" sequence.
* Expand the FAQ from 3 to 12 entries answering the most common questions
  about AI publishing workflows, draft-only mode, SEO-plugin compatibility,
  performance, multisite, privacy, and uninstall behaviour.
* Refresh the `Tags` line with more specific search terms
  (`agentic seo`, `ai content`, `ai writer`, `content automation`, `seo`).

= 0.6.1 =
* Security & WP-coding-standards pass on the settings page and REST handler
  ahead of the WordPress.org re-review:
  * Status-redirect query args (`?visibility_status=...&visibility_msg=...`)
    are now nonce-protected, so a crafted URL can no longer inject a spoofed
    admin notice into the Settings page.
  * `wp_die(__(...))` upgraded to `wp_die(esc_html__(...))` on the
    permission-denied paths.
  * URL output in the settings template now escapes at echo time with
    `esc_url()` (variables were already escape-on-assign — this is the
    belt-and-braces "escape late" pattern WP coding standards prefer).
  * Media-upload route: `parse_url()` → `wp_parse_url()` and
    `@unlink($tmp)` → `wp_delete_file($tmp)` (use the WordPress wrappers
    so filter hooks run and the filesystem op doesn't silent-fail).
* `readme.txt` `Tested up to: 6.9`.

= 0.6.0 =
* Rebrand to **Agentic SEO for Visibility** — display name, slug
  (`agentic-seo-for-visibility`), text domain, and Settings submenu
  ("Agentic SEO") updated to follow WordPress.org plugin-directory naming
  guidance for plugins that integrate with a named external service.
  Internal REST namespace, option keys, and cron action names are
  unchanged so pre-release test installs continue to work after update.
* `readme.txt` now includes an **External services** section listing
  every outbound network call the plugin makes (pair, heartbeat,
  disconnect), what is sent, and explaining that a Visibility account is
  required.

= 0.4.3 =
* Icon polish — the bundled brand icon (Settings → Visibility, and the
  wp.org listing assets) now uses a shifted viewBox so the sonar C-shape
  sits visually centred in the square canvas. Previous renders looked
  like the icon was cropped on the right because the dot was at the
  geometric centre but the C's visual mass extends only leftward.

= 0.4.2 =
* Inline paste button in the pairing-code input — one click pulls the code
  from your clipboard so you don't have to right-click → paste. Falls back
  to focusing the input when the browser blocks clipboard reads.

= 0.4.1 =
* Disconnect now actually disconnects on both sides. The Disconnect button
  on Settings → Visibility used to wipe the local options only, leaving the
  Visibility project still marked "Connected via plugin" until the next
  failed publish reverified it. The plugin now calls a new server endpoint
  (POST /api/wordpress/plugin/disconnect) before wiping local state, so
  Visibility removes the project's site row immediately. Local teardown
  still completes even if Visibility is unreachable.

= 0.4.0 =
* Expanded REST surface — agents can now manage everything end-to-end through
  the plugin instead of hitting wp-json directly:
  - GET /posts (list with search, status filter, pagination)
  - DELETE /posts/{id} (trash or force-delete)
  - GET /categories + POST /categories
  - GET /tags + POST /tags
  - GET /media + POST /media (upload from a remote source_url)
  - Post create/update now accept categories[], tags[], featured_media, date
* Post responses now include categories[], tags[], featured media, full content
  + excerpt — no need to call out to wp-json/wp/v2 for the same data.
* /health response now includes adminUrl, timezone, and post counts (publish,
  draft, pending, future, private, trash).
* Security fix: explicit `Cache-Control: private, no-store, no-cache` headers
  on every /visibility/v1/* response so page caches (LiteSpeed, WP Rocket,
  Cloudflare, etc.) can't serve a stale unauthenticated body to a different
  caller. Earlier versions relied on WP's default headers, which LiteSpeed
  was overriding.

= 0.3.1 =
* Fix `modified` field returning a zero date ("-001-11-30T00:00:00+00:00")
  for freshly created posts where post_modified_gmt hadn't been normalised
  yet. Falls back to current GMT time when the stored value is empty/zero.

= 0.3.0 =
* Settings page now shows the connected company and project names (not just
  the UUID). Names are returned from the pair endpoint and refreshed on each
  daily heartbeat, so renames in Visibility surface here automatically.
* New "Last seen" row showing when the daily heartbeat last reached Visibility.

= 0.2.0 =
* Settings page links to root of Visibility instead of /integrations.
* Plugin REST: added GET /wp-json/visibility/v1/posts/{id} for verification.
* Post create/update responses now include `editUrl` (wp-admin link) so the
  agent + user have something they can open even when the post is a draft
  (drafts return 404 to anonymous visitors, which is normal WP behaviour).

= 0.1.0 =
* Initial release: pairing flow, REST endpoints for post create/update.
