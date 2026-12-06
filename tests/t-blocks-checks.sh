#!/bin/bash
# #567: blockSummary reports what the block editor and the browser trip over:
# a page-head tag written as words in the text (a <title> hides the rest of the
# live page), HTML that doesn't close inside a block, and (t-faq-blocks.sh) a FAQ
# block whose attributes and HTML differ; core image / list / quote / code
# blocks whose HTML doesn't match their attributes (#573), and a core heading whose
# <hN> tag isn't its level (#567 re-QA). The four posts from the issue: three
# broken ones are reported, the good one (tags in backticks) is not; the editor
# result is read in headless Chrome as a control. Needs NODE_PATH + Chrome.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}; BASE="http://localhost:$((PORT_BASE+S))"
editor() { NODE_PATH=${NODE_PATH:-/tmp/pw/node_modules} node editor-check.js "$BASE" "$@"; }
post() { python3 - "$1" "$2" <<'PY' | api $S POST /posts "$(cat)" | jget "['id']"
import json,sys; print(json.dumps({"title":sys.argv[1],"status":"draft","content":sys.argv[2]}))
PY
}
P1=$(post "tags-in-prose" '<!-- wp:paragraph -->
<p>Always add a <title> tag and a description, then one <h1> per page.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>More text after it.</p>
<!-- /wp:paragraph -->')
P2=$(post "tags-in-table" '<!-- wp:table -->
<figure class="wp-block-table"><table><tbody><tr><td>Title</td><td>Use one <title> per page</td></tr></tbody></table></figure>
<!-- /wp:table -->')
P3=$(post "tags-in-list" '<!-- wp:list -->
<ul class="wp-block-list"><!-- wp:list-item -->
<li>One <h1> per page</li>
<!-- /wp:list-item -->

<!-- wp:list-item -->
<li>A <title> in the head</li>
<!-- /wp:list-item --></ul>
<!-- /wp:list -->')
P4=$(post "tags-in-backticks" '<!-- wp:paragraph -->
<p>Always add a <code>&lt;title&gt;</code> tag and a description, then one <code>&lt;h1&gt;</code> per page.</p>
<!-- /wp:paragraph -->')
sum() { api $S GET "/posts/$1?include=blocks" | jget "str(sorted(set(p['kind'] for p in d['blockSummary']['problems'])))"; }
check "$(sum $P1)" "['head_tag', 'unbalanced']" "prose with <title>/<h1> as words: head tag + unclosed HTML reported"
check "$(sum $P2)" "['head_tag', 'unbalanced']" "table: reported"
check "$(sum $P3)" "['head_tag', 'unbalanced']" "list: reported (in the list items)"
check "$(sum $P4)" "[]" "the same text in backticks: nothing reported"
check "$(api $S GET "/posts/$P1?include=blocks" | jget "len(d['blockSummary']['invalid']) >= 2 and '<title>' in ' '.join(d['blockSummary']['invalid'])")" "True" "blockSummary.invalid explains it in words"
check "$(api $S GET "/posts/$P3?include=blocks" | jget "str(sorted(set(p['path'] for p in d['blockSummary']['problems'])))")" "['0.0', '0.1']" "problems point at the nested blocks"
# Control: what the editor says about the same four posts.
E=$(editor $P1 $P2 $P3 $P4)
check "$(echo "$E" | python3 -c "import sys,json; print([bool(json.loads(l)['invalid']) for l in sys.stdin])")" "[True, True, True, False]" "editor (control): the first three have invalid blocks, the fourth is fine"
# A good page with HTML blocks, embeds and a self-closed <br/> is not flagged.
P5=$(post "fine" '<!-- wp:html -->
<div><link rel="stylesheet" href="x.css"><p>raw <b>html</b></div>
<!-- /wp:html -->

<!-- wp:paragraph -->
<p>Line<br/>break and <a href="/x">a link</a>.</p>
<!-- /wp:paragraph -->

<!-- wp:list -->
<ul class="wp-block-list"><!-- wp:list-item -->
<li>One</li>
<!-- /wp:list-item --></ul>
<!-- /wp:list -->')
check "$(sum $P5)" "[]" "custom HTML block, <br/>, nested list: nothing reported"
# #573: core blocks whose HTML says what their attributes don't. Each is checked
# against the editor too (control), then the good forms are not flagged.
$CTR cp fixtures/og-1200x630.png ${CPFX}$S:/var/www/html/wp-content/og-fixture.png 2>/dev/null; true
MID=$($WP $S media import /var/www/html/wp-content/og-fixture.png --porcelain 2>/dev/null | tr -d '\r' | tail -1)
IMGURL=$($WP $S eval "echo wp_get_attachment_url($MID);" | tr -d '\r')
B1=$(post "img no id" "<!-- wp:image -->
<figure class=\"wp-block-image\"><img src=\"$IMGURL\" alt=\"x\" class=\"wp-image-$MID\"/></figure>
<!-- /wp:image -->")
B2=$(post "plain quote" '<!-- wp:quote -->
<blockquote class="wp-block-quote">Quality beats quantity.</blockquote>
<!-- /wp:quote -->')
B3=$(post "pre no code" '<!-- wp:code -->
<pre class="wp-block-code">User-agent: *</pre>
<!-- /wp:code -->')
B4=$(post "ol start" '<!-- wp:list {"ordered":true} -->
<ol start="3" class="wp-block-list"><!-- wp:list-item -->
<li>Three</li>
<!-- /wp:list-item --></ol>
<!-- /wp:list -->')
G1=$(post "good forms" "<!-- wp:image {\"id\":$MID} -->
<figure class=\"wp-block-image\"><img src=\"$IMGURL\" alt=\"x\" class=\"wp-image-$MID\"/></figure>
<!-- /wp:image -->

<!-- wp:quote -->
<blockquote class=\"wp-block-quote\"><!-- wp:paragraph -->
<p>Quality beats quantity.</p>
<!-- /wp:paragraph --></blockquote>
<!-- /wp:quote -->

<!-- wp:code -->
<pre class=\"wp-block-code\"><code>User-agent: *</code></pre>
<!-- /wp:code -->

<!-- wp:list {\"ordered\":true,\"start\":3} -->
<ol start=\"3\" class=\"wp-block-list\"><!-- wp:list-item -->
<li>Three</li>
<!-- /wp:list-item --></ol>
<!-- /wp:list -->")
# #567 re-QA: a heading whose <hN> isn't its "level" (2 when the attribute is missing).
B5=$(post "heading level 3, h2 tag" '<!-- wp:heading {"level":3} -->
<h2 class="wp-block-heading">Level three in the comment, h2 in the HTML</h2>
<!-- /wp:heading -->')
B6=$(post "heading no level, h3 tag" '<!-- wp:heading -->
<h3 class="wp-block-heading">No level in the comment, h3 in the HTML</h3>
<!-- /wp:heading -->')
G2=$(post "headings written correctly" '<!-- wp:heading -->
<h2 class="wp-block-heading">No level, h2</h2>
<!-- /wp:heading -->

<!-- wp:heading {"level":3} -->
<h3 class="wp-block-heading">Level 3, h3</h3>
<!-- /wp:heading -->')
for p in "$B1 core/image" "$B2 core/quote" "$B3 core/code" "$B4 core/list" "$B5 core/heading" "$B6 core/heading"; do set -- $p
  check "$(sum $1)" "['block_attrs']" "$2 with HTML its attributes don't match: reported"
done
check "$(api $S GET "/posts/$B5?include=blocks" | jget "d['blockSummary']['problems'][0]['detail']")" 'Block 0 (core/heading): the heading is <h2> but the block says level 3 (set "level":2 in the block comment); the block editor marks it invalid.' "heading level 3 with <h2>: says which tag and which level"
check "$(api $S GET "/posts/$B6?include=blocks" | jget "'<h3> but the block says level 2 (add \"level\":3 to' in d['blockSummary']['problems'][0]['detail']")" "True" "heading with no level and <h3>: level 2 assumed, says to add \"level\":3"
check "$(sum $G1)" "[]" "the same blocks written correctly: nothing reported"
check "$(sum $G2)" "[]" "headings: h2 with no level and h3 with level 3: nothing reported"
E=$(editor $B5 $B6 $G2)
check "$(echo "$E" | python3 -c "import sys,json; print([bool(json.loads(l)['invalid']) for l in sys.stdin])")" "[True, True, False]" "editor (control) agrees on the headings: two invalid, the good ones valid"
E=$(editor $B1 $B2 $B3 $B4 $G1)
# WordPress before 6.2 has no inner blocks in quotes and lists, so the "good" forms are newer than its editor.
if [ "$($WP $S eval 'echo version_compare(get_bloginfo("version"), "6.2", ">=") ? 1 : 0;')" = 1 ]; then GOOD=False; else GOOD=True; fi
check "$(echo "$E" | python3 -c "import sys,json; print([bool(json.loads(l)['invalid']) for l in sys.stdin])")" "[True, True, True, True, $GOOD]" "editor (control) agrees: four invalid, the good forms valid (WordPress 6.2+)"
# #916: code with a language class, an aligned cell, a table without <tbody>, a <caption>; #917: the <blockquote><p>
# quote the editor still accepts (migrated silently). Each bad form is reported and invalid in the editor; the good forms
# (what core's save() writes, which the app now builds) are not reported and valid.
C1=$(post "code with language class" '<!-- wp:code -->
<pre class="wp-block-code"><code class="language-js">const a = 1;</code></pre>
<!-- /wp:code -->')
C2=$(post "table cell align" '<!-- wp:table -->
<figure class="wp-block-table"><table><thead><tr><th align="left">A</th></tr></thead><tbody><tr><td align="left">1</td></tr></tbody></table></figure>
<!-- /wp:table -->')
C3=$(post "table without tbody" '<!-- wp:table -->
<figure class="wp-block-table"><table><tr><th>Plan</th></tr><tr><td>Pro</td></tr></table></figure>
<!-- /wp:table -->')
C4=$(post "table with caption" '<!-- wp:table -->
<figure class="wp-block-table"><table><caption>Prices</caption><thead><tr><th>Plan</th></tr></thead><tbody><tr><td>Pro</td></tr></tbody></table></figure>
<!-- /wp:table -->')
G3=$(post "code and tables as core saves them" '<!-- wp:code -->
<pre class="wp-block-code"><code>const a = 1;</code></pre>
<!-- /wp:code -->

<!-- wp:table {"hasFixedLayout":true} -->
<figure class="wp-block-table"><table class="has-fixed-layout"><thead><tr><th class="has-text-align-left" data-align="left">A</th></tr></thead><tbody><tr><td class="has-text-align-left" data-align="left">1</td></tr></tbody></table><figcaption class="wp-element-caption">Prices</figcaption></figure>
<!-- /wp:table -->')
G4=$(post "quote, deprecated p form" '<!-- wp:quote -->
<blockquote class="wp-block-quote"><p>Quality beats quantity.</p><cite>Ann</cite></blockquote>
<!-- /wp:quote -->')
for p in "$C1 core/code" "$C2 core/table" "$C3 core/table" "$C4 core/table"; do set -- $p
  check "$(sum $1)" "['block_attrs']" "#916: $2 the editor rebuilds differently: reported"
done
check "$(api $S GET "/posts/$C1?include=blocks" | jget "'class=\"language-js\"' in d['blockSummary']['problems'][0]['detail']")" "True" "#916: the code block's reason names the class"
check "$(sum $G3)" "[]" "#916: code and table as core saves them: nothing reported"
check "$(sum $G4)" "[]" "#917: a <blockquote><p> quote (older form the editor migrates): nothing reported"
E=$(editor $C1 $C2 $C3 $C4 $G3 $G4)
# The table's figcaption class (wp-element-caption) is WordPress 6.3+, so on an older editor the good table form is newer than it.
if [ "$($WP $S eval 'echo version_compare(get_bloginfo("version"), "6.3", ">=") ? 1 : 0;')" = 1 ]; then GOOD3=False; else GOOD3=True; fi
check "$(echo "$E" | python3 -c "import sys,json; print([bool(json.loads(l)['invalid']) for l in sys.stdin])")" "[True, True, True, True, $GOOD3, False]" "#916/#917: editor (control) agrees: four invalid, the good forms (WordPress 6.3+) and the <blockquote><p> quote valid"
for p in $C1 $C2 $C3 $C4 $G3 $G4; do $WP $S post delete $p --force >/dev/null; done
for p in $B1 $B2 $B3 $B4 $B5 $B6 $G1 $G2; do $WP $S post delete $p --force >/dev/null; done
$WP $S post delete $MID --force >/dev/null

for p in $P1 $P2 $P3 $P4 $P5; do $WP $S post delete $p --force >/dev/null; done
summary
