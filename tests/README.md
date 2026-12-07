# Plugin checks

End-to-end shell checks run against local Docker WordPress sites (not shipped
in the plugin zip). Each site exposes the plugin with a fixed test token:

| Site | URL | Token | Setup |
|---|---|---|---|
| 1 | http://localhost:8181 | `vis-test-token-1` | Twenty Twenty-Five, Gutenberg, no SEO plugin |
| 2 | http://localhost:8182 | `vis-test-token-2` | Twenty Twenty-One + Classic Editor + Yoast SEO |
| 3 | http://localhost:8183 | `vis-test-token-3` | Twenty Twenty-Five + Rank Math |
| 4 | http://localhost:8184 | `vis-test-token-4` | Twenty Twenty-Five + All in One SEO |
| 5 | http://localhost:8185 | `vis-test-token-5` | PHP 7.4 + WordPress 6.0, no SEO plugin |
| 6 | http://localhost:8186 | `vis-test-token-6` | Astra + Elementor + Rank Math (T3) |
| 7 | http://localhost:8187 | `vis-test-token-7` | ACF + The SEO Framework + Meta Box + Pods (T6), Astra/GeneratePress/Kadence/OceanWP installed |
| 8 | http://localhost:8188 | `vis-test-token-8` | Twenty Twenty-Five + SEOPress |
| 9 | http://localhost:8189 | `vis-test-token-9` | Twenty Twenty-Five + Slim SEO |
| 10 | http://localhost:8190 | `vis-test-token-10` | Secure Custom Fields (repeater) |
| 11 | http://localhost:8191 | `vis-test-token-11` | Astra, GeneratePress, Kadence, OceanWP installed (theme options) |

Sites are created with `/home/tulasinath/viswp/site.sh <n> <php> [wp-version]`
(MariaDB container `viswp-db`, WP admin `admin`/`admin`); `sync.sh` copies the
working plugin into every running site.

Most single-site checks take `SITE=N` (default 1); `t3-schema.sh` and
`t-seo-adapters.sh` take `SITES="1 2"`.

`lib.sh` expects a `wp.sh <site> <wp-cli args>` wrapper (path in `WP`) that
runs WP-CLI against the site, and the plugin copied into each site.

- `lint.sh` — `php -l` on every plugin file under PHP 7.4 and 8.3.
- `t11-custom-html.sh` — editing one block leaves a Custom HTML block byte-identical (#276).
- `t4-aioseo.sh` — AIOSEO title/description/canonical/robots/OG show in the rendered head (#268).
- `t12-reliability.sh` + `mock-api.py` — an approved request runs once when the report fails, and when push and cron race (#272).
- `t3-schema.sh` + `jsonld-check.py` — injected JSON-LD appears exactly once on no-plugin, Yoast, Rank Math and AIOSEO sites (#267).
- `baseline.sh <ref> <test>` — run a check against an older plugin version (e.g. `5ffda1f` = 0.9.1).
- `t15-internal-links.sh` — internal_link.suggest links a phrase once, not in links/headings/code; 0 links is an error (#266).
- `unit/run.sh` — standalone PHP unit tests (no WordPress) on PHP 7.4 and 8.3.
- `t13-owner-switches.sh` — publishing off / paused are enforced by the plugin (#273).
- `t16-uninstall.sh` — uninstall leaves no visibility_* options, transients or cron events (#281).
- `t-read.sh` — rich read of a page (type, editor, blocks with paths, SEO values + rendered, images), list by type/parent, stale modifiedGmt -> conflict (#284).
- `t-capabilities.sh` — GET /capabilities on an Elementor + Yoast + WP Rocket (detection stub) + LiteSpeed site and the others (#294).
- `t-seo-adapters.sh` + `head-check.py` — seo_meta.update on no-plugin, Yoast, Rank Math, AIOSEO sites: each tag once in the rendered head, before/after, unsupportedFields, clearing, category SEO (#287, #311–#313).
- `t-seopress-standdown.sh` — on a SEOPress site our head prints nothing, fields land in SEOPress's keys, one title/description on the page, rollback (#282, #314). `t-seo-adapters.sh` and `t3-schema.sh` take `SITES=8` too.
- `fixtures/og-1200x630.png` — test image (Rank Math only prints images of at least 200x200 from the media library).
- `t-media.sh` — POST /media: alt, title, caption, readable file name, attached to the post, one upload per source URL, GET /media?id= (#310 plugin part).
- `t2-classic.sh` — Classic Editor edit keeps shortcodes, wpautop paragraphs and embeds; `post.edit_parts` on classic paths (T2, #285).
- `t14-rollback.sh` — every write returns `changeId`; rollback restores content and SEO (front end too), a created draft is trashed, rollback after a manual edit is a 409 conflict (T14, #291). `SITES="1 2 4"`.
- `t-cache-purge.sh` — only the changed page's cache is purged and `cachePurged` lists it (WP Rocket stub with a purge log); `[]` without a cache plugin (#293).
- `t-author.sh` — new drafts get the default author (admin, then the user picked in the settings dropdown), edits keep the author, a deleted user falls back to the first administrator with a notice (#275).
- `t13-owner-controls.sh` — controls pushed from Visibility (actions, content types, locked pages) enforced on actions and REST; Visibility's own drafts count as create_drafts; the WordPress Pause button refuses every write, sends a heartbeat at once and is not cleared by `disabled:false`; `controls:null` resets (T13, #295).
- `t-fields-meta.sh` — `/fields/schema`, registered meta read and written only when allowlisted and edit_fields is on, denied/unknown keys and bad values refused, rollback (#288).
- `t-builder-shared.sh` — a builder page reports `builder:<slug>`/writable; without a writing adapter edit_parts is refused as unsupported and post_content untouched (#286).
- `t-block-plugins.sh` — edits inside Spectra / Kadence Blocks / GenerateBlocks blocks: only the target text/alt changes, block attributes kept, the rendered page identical apart from the edit, rollback (#317–#319).
- `t3-elementor.sh` — Elementor widget edits by elementId (heading text/level, image alt, button link): front end, CSS regenerated, page opens in the Elementor editor, other widgets untouched, rollback, Rank Math schema once (T3, #320). Site 6.
- `t6-fields.sh` — ACF fields listed with types, read, updated by field key only when allowlisted, refusals (outside list, token key, bad choice/URL, all-or-nothing), rollback restores them; `SOURCES="acf metabox pods"` adds Meta Box / Pods (T6, #321–#323). Site 7 + `mu/vis-fields-fixture.php`.
- `t6-repeater.sh` — repeater rows (typed sub fields, row image) and an image field updated by key, bad rows refused, rollback (T6, #321). Site 10: Secure Custom Fields (ACF's free fork with repeater, same API as ACF Pro).
- `t-theme-options.sh` — theme page options listed per theme, refused until allowlisted, value checked against the theme's choices, front end changes, rollback (#324–#327). Site 11, `THEMES="…"`.
- `t9-cache.sh` — with a real cache plugin caching pages (browser Accept header), a change shows on the live page at once, another cached page stays cached, `cachePurged` names the cache (T9, #328–#333). `SITE=N CACHE="WP Super Cache"`. Sites are created per cache plugin and removed after the row.
- `t9-litespeed.sh` — LiteSpeed Cache: the X-LiteSpeed-Purge header tags only the changed post, never `*` (#330).
- `t9-cloudflare.sh` + `cf-mock.py` — Cloudflare plugin connected (token, zone, APO) against a mocked Cloudflare API: only the changed page's URLs are purged in the site's zone, never everything; a Cloudflare error is not reported as purged; not connected = not listed (#333).
- `t8-polylang.sh` — Polylang en/fr: language + translations on read, `?lang=`, edits refused without/with the wrong language, the translation untouched when the source is edited, a draft created in a language and linked to its source (T8, #334).
- Phase 3 (0.12.0). Every script takes `WP`, `PORT_BASE`, `CTR` (docker|podman) and `CPFX` (container prefix) so it runs against another set of sites, e.g. `WP=~/viswp3/wp.sh PORT_BASE=8280 CTR=podman CPFX=viswp3-`.
  - `t7-woocommerce.sh` — real WooCommerce + Yoast: product words + SEO changed, price/stock/SKU/tax/shipping/variations refused with nothing written, product category text + SEO, rollback, only the product's cache cleared (T7, #289).
  - `t8-wpml.sh` — real WPML (en/fr): language + translations, `?lang=`, refusals, translation untouched, draft linked as a translation; `WCML=1` adds WooCommerce Multilingual products (T8, #340).
  - `t8-polylang.sh` `PLLWC=1` — Polylang (Pro) + Polylang for WooCommerce products (#290).
  - `t4-divi.sh` — real Divi 4: module edits keep every other attribute byte-identical, front end, Visual Builder loads, rollback, AIOSEO title (T4, #335).
  - `t5-wpbakery.sh` — WPBakery **stand-in** (T5, #336). `t6-jetengine.sh` — JetEngine **stand-in** (#337). `t9-paid-caches.sh` — WP Rocket / Kinsta / WP Engine **stand-ins** (T9, #338, #339). `REAL_ROCKET=1` runs it against the **real WP Rocket** instead (built from github.com/wp-media/wp-rocket: tagged source + `composer install --no-dev`; the page cache and `rocket_clean_post` only load with `WP_ROCKET_KEY` (8 chars) + `WP_ROCKET_EMAIL` defined in wp-config, any values work offline): page A's cache file gone and fresh, page B's untouched, `cachePurged` names WP Rocket, a draft and a purge that can't delete the file are not reported.
  - `standins/` — test-only stand-ins for paid plugins and other plugins' behaviour (never shipped).
- `t1-block-edit.sh` — `post.edit_parts` changes only the target block (text, heading level, alt, href, insert/remove), block template reported, slug-change rules (T1, T11, #285).
- 2.0.0 (parked items from the roadmap, run against the `viswp5-` podman sites: `WP=~/viswp5/wp.sh PORT_BASE=8380 CTR=podman CPFX=viswp5-`).
  - `t10-redirects.sh` — `EXPECT=<provider>`: redirect created in the site's redirect plugin (or the plugin's own store, `EXPECT=visibility`), live old address 301s, conflict / loop / source==target refused, chain warned, `GET /redirects?source=`, delete, rollback of create and delete, automatic 301 on a published page's slug change (rolled back with it, rename-back doesn't loop), owner "redirects" switch; Redirection: "Visibility" group, group 1 deleted (#270), group by name (T10, #292, C-31…C-36).
  - `t-quiet-site.sh` — WP-Cron disabled, no visitor: a pushed approval runs in the same request; an approval only in the inbox (missed push) runs right after Visibility's next call; `capabilities.cron` lastTickAt / lastTickVia / systemCron; a `wp cron event run` tick is reported as system cron (#280). Uses `mock-api.py`.
  - `t-signing.sh` + `sign.py` — signing v1 (#296): bearer-only still accepted; signed GET/PATCH/POST on pretty and `?rest_route=` URLs and with `X-HTTP-Method-Override`; replayed nonce, 400 s old timestamp, wrong key, body changed after signing refused; `requireSignature` refuses bearer-only; `/auth/rotate` gives the same pending token until it is used, both tokens work until then, then the old one is refused and the heartbeat goes out with the new one. `sign.py` signs exactly as the app does.
  - `t-bulk-alt.sh` — `GET /media?missingAlt=1` (with `usedIn`), `media.bulk_alt` on 50 images: library alt/title/caption, the alt inside core/image blocks and classic `<img>` of the pages showing them (hand-written page alt kept, nothing else in the page changed), live HTML, one changeId rolls all back byte-identically, conflict after a manual edit, >50 refused, owner images switch and locked pages (#297).
  - `t-beaver.sh` + `fixtures/bb-page.php` — real Beaver Builder Lite: a page built through its own model; modules read in order; heading text/level, rich text find/replace, photo alt (library) and caption, button link, callout title changed by node id with every other setting identical; live page, post_content re-rendered, builder draft carries the change, editor still opens; unknown attribute/node, stale modifiedGmt and unpublished builder changes refused; rollback exact (C-37). Site 2.
  - `t-readonly-builders.sh` — Bricks / Oxygen (classic and 6) / Breakdance, **stand-in** that only defines each builder's version constant; page data written in each builder's documented format: detected read-only, `builder:<slug>`, elements with text/level/link/alt in order, edits refused ("can only read") with nothing written, SEO still writable (C-38, C-39, C-40). Site 2.
  - `t-theme-seo.sh` — `THEME=divi` (real Divi 4.21, local copy) / `genesis` / `avada` (**stand-ins** in `standins/themes/`), no SEO plugin: capabilities.seo names the theme, title/description/robots written into the theme's own fields (Divi's configured custom fields, `_genesis_*`, Avada `_fusion`), each tag once in the live head whether the theme or Visibility prints it, Avada OG fields refused while Avada prints OG, rollback (C-41).
  - `t-translatepress.sh` — real TranslatePress (en + fr): detected read-only, page language = default with translated URLs, edits in the default language work, edits / REST / a translated draft in fr refused with `language_unsupported`, nothing written (C-42).
  - `t-carbon.sh` + `fixtures/vis-carbon-fixture.php` — real Carbon Fields 3.6.11 library (GitHub): page container fields listed with types/choices per post type, refused until allowlisted, written through `carbon_set_post_meta` and read back by Carbon, bad choice / complex / token-like / non-image refused, rollback (C-43). `CF_DIR` = unpacked library.
  - 2.0.0 was also checked on WordPress 6.0 / PHP 7.4 (site 5): `t10-redirects.sh EXPECT=visibility`, `t-signing.sh`, `t-quiet-site.sh`, `t-bulk-alt.sh`, `t1-block-edit.sh`, `t-read.sh`, `t14-rollback.sh`, `t16-uninstall.sh` (`SITE=5 SYNC=~/viswp5/sync.sh`). Latest: WordPress 7.1.4 / PHP 8.3. `wp plugin check agentic-seo-visibility`: no errors.
- 2.1.0 (run against the `viswp5-` podman sites, site 1 = WordPress 7.1 / PHP 8.3, site 5 = WordPress 6.0 / PHP 7.4; `lint.sh` takes `CTR=podman`).
  - `t-meta.sh` — `GET /posts/{id}?include=meta`: every meta key listed (registered or not), secrets / housekeeping / Visibility keys left out, page builder data masked, SEO plugin keys read-only, 4 KB cut with `truncated`, arrays/objects JSON-safe, several values as a list; `meta.update`: refused without controls / outside the allowlist / for denied keys even when allowlisted, registered types checked (integer, boolean, array with its REST schema), HTML through kses, a new unregistered key only when named exactly, `anyPostMeta` mode (existing or registered keys only), all or nothing, stale modifiedGmt, `fields.update meta:<protected key>`, edit_fields switch, locked page, rollback.
  - `t-seo-custom.sh` + `standins/editorial-seo-standin.php` — an SEO plugin Visibility doesn't know (registered `_sse_seo_*` meta, prints its own tags): `capabilities.seoPlugin` custom + prefix + keys, `include=seo` current values, `seo_meta.update` into the plugin's keys (keywords primary first, robots as `noindex`/`nofollow`), `seoPlugin: custom:_sse_seo_`, live head has each tag once (`head-check.py`), OG refused, meta.update can't write the SEO keys, rollback, pages too.
  - `t-blocks-summary.sh` — `include=blocks` → `blockSummary`: items with attrs / innerBlocks / htmlLength, classic parts counted, hints for not-in-blocks, unknown block type, unbalanced block comments.
- 2.1.3, #991 (7 Dec): `t-bulk-alt.sh` 34/34 on site 1 (twice): a full-body PATCH holding the version read just before media.bulk_alt gets `visibility_conflict` in 8 of 8 tries and the new alt stays (old code: 6 of 8 overwritten); a page whose lock is held elsewhere is in `postsBusy`, not in `postsUpdated`, and not counted in `blocksUpdated`.
- 2.1.3, #923 (6 Dec): `t-quiet-site.sh` 19/19 on site 1 (Apache + mod_php): with `zlib.output_compression` on, a late catch-up with 3 approved rows and a 2 s Visibility leaves the request at 0.02 s and runs nothing in it (old code: 2.1 s, 3 drafts made inside it); the next request without compression catches up after its answer.
- 2.1.3, #920 / #922 (6 Dec): `t-terms.sh` 25/25 on site 1 and site 5 (term.create and term.update keep a description's basic HTML, a script is still removed); `t-bulk-alt.sh` 27/27 on site 1 with an edit_parts racing media.bulk_alt at six delays (none lost; on the old code 2 of 6 were lost); `lint.sh`.
- 2.1.3, #916 / #917 (6 Dec): `t-blocks-checks.sh` 28/28 on site 1 (WordPress 7.1), site 5 (6.0) and site 6, with a code block with a language class, a table cell `align`, a table without `<tbody>` and a `<caption>` reported (and invalid in the editor), the forms core saves not reported, and a `<blockquote><p>` quote not reported (valid in the editor); `lint.sh` (PHP 7.4 and 8.3).
- 2.1.3, #990 (7 Dec): `t-media-privacy.sh` 8/8 on site 2 and `SITE=6 SUB=/shop/` (missing-alt list and `GET /media?id=` scrubbed; undo restores the real title); `t-minimize.sh` 26/26 and `t-bulk-alt.sh` 27/27 on site 2.
- 2.1.3, #927 (6 Dec): `t-minimize.sh` 26/26 on site 1, `SITE=6 SUB=/shop/` and site 5 (WordPress 6.0 / PHP 7.4), with a registered `team_contact` key holding personal data (no sample), a two-group mobile and an IPv4-mapped IPv6 through `scrub()`, ordinary numbers left alone, and the featured image's caption and title scrubbed in the post summary; `t-profile.sh` 15/15 and `t-meta.sh` 45/45 on site 1 and `/shop/`; `lint.sh CTR=podman` (PHP 7.4 and 8.3).
- 2.1.3, #590 re-test (4 Dec): `t-minimize.sh` 20/20 on site 1, `/shop/` (site 6) and site 5 (WordPress 6.0 / PHP 7.4); `t-profile.sh` 15/15 and `t-meta.sh` 45/45 on site 1 and `/shop/`; `lint.sh CTR=podman` on PHP 7.4 and 8.3. `t-profile.sh` now expects a key agents may not change to be listed without a sample.
- 2.1.2 (viswp5- podman sites: site 1 = WordPress 7.1 / PHP 8.3, site 5 = WordPress 6.0 / PHP 7.4; site 2 = Rank Math, site 3 = Yoast, site 6 = subdirectory multisite with /shop/). `editor-check.js` opens posts in the real block editor (headless Chrome, `NODE_PATH` with playwright-core, `CHROME`) and prints each block's `isValid`.
  - `t12-reliability.sh` — ten edits at once with the same modifiedGmt: one ok, nine conflicts; ten undos at once: one (#568).
  - `t-version-report.sh` — the check-in after an update runs after the page is sent (slow Visibility), is retried until it works, once (#569, #564).
  - `t-lifecycle.sh` — #591: disconnect on one network sub-site leaves the other paired and working; a request with the old key is refused; deleting the WordPress user who connected the site clears `visibility_paired_by`; no personal-data exporter/eraser is registered; uninstall (local) removes options, transients, the change table and cron on a site. `SITE=6` (sub-sites `/` and `/shop/`).
  - `t-minimize.sh` — #590: with synthetic personal data in unrelated post meta, a meta sample and the featured image's description, the default read has no meta list and a slim featured image, `include=meta` names every key but sends a value only for the allowed one (personal ones say so), `/profile` names every meta key but keeps a sample only for the allowed one (the 4 Dec re-test's `internal_notes`, `crm_ref`, `ipv6_seen`, `visitor_name` and a plain `reading_time` have none), `GET /media?id=` keeps every field, an allowed `meta.update` applies and rolls back, a not-allowed one is refused. `SITE=6 SUB=/shop/` for a network sub-site. `t-meta.sh` checks values with the keys allowed.
  - `t-privacy.sh` — #589: the disclosure and the privacy-policy link are on Agentic SEO › Connection before the pairing-code field and while connected, with disconnect vs delete vs deleting data in Visibility; a trace of the plugin's real pair and heartbeat calls (to `mock-api.py`) has exactly the documented fields and no key; WordPress's Privacy Policy Guide shows the suggested text, the site's own policy page is unchanged. `SITE=6 SUB=/shop/` for a network sub-site. Sets `VISIBILITY_ALLOW_HTTP` for the run (test sites are http) and puts the site's own pairing back.
  - `t-version-report-buffers.sh` + `standins/outer-buffer-standin.php` — the same first page with another plugin's output buffer that makes the page longer (`grow`) or shorter (`shrink`, like LiteSpeed Cache), and none: body ends with `</html>`, a Content-Length equals the bytes received, under 1 s with Visibility answering in 9 s and in 2 s, the check-in handed to WP-Cron when a buffer is there, the version reported exactly once (#569, #738). `LSCACHE=1` adds the real LiteSpeed Cache (installed for the run), `REPORT_VIA=rest` delivers the delayed check-in through Visibility's next call instead of WP-Cron. Resets the version straight in the DB (`DBCTR`, default `${CPFX}db`) because WP-CLI runs `init` itself.
  - `t-quiet-site.sh` — 100 unreported results and a slow Visibility: the request is answered at once, at most 5 reported per catch-up (#583).
  - `t-multisite.sh` — `SITE=6`: every site of the network gets both jobs; network deactivation clears them (#570).
  - `t-read.sh` — status=trash, unknown status, language without a language plugin (#576). `t-terms.sh` — categoriesNotFound / tagsNotFound (#563).
  - `t-schedule.sh` — post.schedule and PATCH keep status future and the date (#572).
  - `t-redirect-sources.sh` + `fixtures/vis-folder-home.php` — sources refused on a root and a folder install (#561).
  - `t-hardening.sh` — https-only pairing (VISIBILITY_ALLOW_HTTP), signed-only for new pairings, 413 / 429 + Retry-After, block and edit limits, POST /auth/disconnect (#565, #580).
  - `t-faq-blocks.sh` — `SITE=2 PLUGIN=rankmath`, `SITE=3 PLUGIN=yoast`, `SITE=1 PLUGIN=none`: POST /blocks/faq FAQ and How-to valid in the editor, FAQ schema on the page, profile faqBlocks, mismatch reported (#571, #567).
  - `t-blocks-checks.sh` — blockSummary.problems for head tags, unclosed HTML and core blocks whose HTML and attributes differ (image, list, quote, code, and a heading whose <hN> isn't its level), each checked against the editor (#567, #573). `t1-block-edit.sh` — plain HTML inserts refused on block pages (#574).
  - `t-admin-copy.sh` — WP admin wording and "any post setting" in the controls table (#581).

