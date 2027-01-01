#!/bin/bash
# WordPress 7.2's new wp_kses parser treats a tag-like word in text (<title>, <style>,
# <textarea>, <script>) as the start of an element that never ends and drops everything
# after it. The plugin runs its own sanitising, and core writes it triggers, on the legacy
# parser: the word is removed and the rest of the text (and the next blocks) stays, as on
# 7.1. Real <script> elements and event attributes are still removed. Other plugins and
# core requests keep 7.2's parser.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}
api $S POST /events/site-config-changed '{"controls":null,"allowPublish":true,"disabled":false}' >/dev/null
N=$RANDOM
body() { python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1"; }
stored() { $WP $S post get $1 --field=post_content; }

for w in title style textarea script; do
  C="<!-- wp:paragraph -->
<p>Add a <$w> word, then more text.</p>
<!-- /wp:paragraph -->

<!-- wp:paragraph -->
<p>Second block $w.</p>
<!-- /wp:paragraph -->"
  # New draft through the REST surface (Visibility_Content::sanitize_update).
  P=$(api $S POST /posts "{\"title\":\"kses $w $N\",\"status\":\"draft\",\"content\":$(body "$C")}" | jget "['id']")
  check "$(stored $P | grep -c 'then more text.')|$(stored $P | grep -c "Second block $w.")" "1|1" "POST /posts: text after <$w> and the next block are kept"
  # New draft through an approved action (Visibility_Executor).
  D=$(action $S post.create_draft "{\"title\":\"kses act $w $N\",\"content\":$(body "$C")}" | jget "d['result']['postId']")
  check "$(stored $D | grep -c 'then more text.')|$(stored $D | grep -c "Second block $w.")" "1|1" "post.create_draft: text after <$w> and the next block are kept"
  # A part edit on an existing page (the editor's replace_text).
  M=$(api $S GET "/posts/$D" | jget "['modifiedGmt']")
  R=$(action $S post.edit_parts "{\"postId\":$D,\"modifiedGmt\":\"$M\",\"edits\":[{\"target\":{\"path\":\"0\"},\"op\":\"replace_text\",\"text\":$(body "Edited: a <$w> word, then the end.")}]}")
  check "$(echo "$R" | jget "d['ok']")|$(stored $D | grep -c 'then the end.')|$(stored $D | grep -c "Second block $w.")" "True|1|1" "edit_parts: text after <$w> kept, other block untouched"
  # Core re-saves the page on publish and on trash / restore: the text must survive those too.
  action $S post.publish "{\"postId\":$D}" >/dev/null
  check "$(stored $D | grep -c 'then the end.')" "1" "publish: text after <$w> still there"
  action $S post.trash "{\"postId\":$D}" >/dev/null; action $S post.restore "{\"postId\":$D}" >/dev/null
  check "$(stored $D | grep -c 'then the end.')" "1" "trash and restore: text after <$w> still there"
  $WP $S post delete $P $D --force >/dev/null
done

# Real script elements and event attributes are still removed.
C='<!-- wp:paragraph -->
<p>ok <img src="x" onerror="alert(1)"> <a href="javascript:alert(2)">l</a></p>
<!-- /wp:paragraph -->

<script>alert(3)</script>

<!-- wp:paragraph -->
<p>after</p>
<!-- /wp:paragraph -->'
P=$(api $S POST /posts "{\"title\":\"kses script $N\",\"status\":\"draft\",\"content\":$(body "$C")}" | jget "['id']")
OUT=$(stored $P)
check "$(grep -c '<script' <<<"$OUT")|$(grep -c 'onerror' <<<"$OUT")|$(grep -c 'javascript:' <<<"$OUT")|$(grep -c '<p>after</p>' <<<"$OUT")" "0|0|0|1" "a real <script>, onerror and javascript: are still removed; the rest is kept"
$WP $S post delete $P --force >/dev/null

# Term descriptions (term.create).
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"Kses $N\",\"description\":$(body '<p>Use a <title> tag, then more.</p>')}")
T=$(echo "$R" | jget "d['result'].get('termId') or d['result'].get('id')")
check "$($WP $S term get category $T --field=description | grep -c 'then more.')" "1" "term.create: description text after <title> kept"
$WP $S term delete category $T >/dev/null

# Nothing is left switched for the rest of the request or for other code.
check "$($WP $S eval 'Visibility_Content::kses_post("<p>x</p>"); try { Visibility_Content::with_legacy_kses(function () { throw new Exception("x"); }); } catch (Exception $e) {} echo has_filter("wp_kses_force_legacy_parser", "__return_true") === false ? "clean" : "left";')" "clean" "the legacy-parser filter is removed afterwards, also after an error"
summary
