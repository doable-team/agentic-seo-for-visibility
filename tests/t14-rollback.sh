#!/bin/bash
# T14 / #291: every write is snapshotted; rollback restores content and SEO
# (and custom fields, see t-fields.sh); rollback after a manual edit -> 409.
# SITES="1 2 4" (no plugin, Yoast, AIOSEO).
cd "$(dirname "$0")"; . ./lib.sh
for S in ${SITES:-1 2 4}; do
  echo "-- site $S"
  C='<!-- wp:paragraph -->
<p>Original text.</p>
<!-- /wp:paragraph -->'
  ID=$(printf '%s' "$C" | $WP $S post create - --post_type=page --post_status=publish --post_title="T14 original $RANDOM" --porcelain | tr -d '\r' | tail -1)
  TITLE0=$($WP $S post get $ID --field=post_title)
  action $S seo_meta.update "{\"postId\":$ID,\"fields\":{\"metaTitle\":\"Original SEO title\",\"metaDescription\":\"Original description\"}}" >/dev/null
  SEO0=$(api $S GET "/posts/$ID" | jget "list((d['seo']['values']['metaTitle'], d['seo']['values']['metaDescription']))")
  check "$SEO0" "['Original SEO title', 'Original description']" "starting SEO values"

  # 1. Content change -> changeId; rollback restores the exact content.
  R=$(action $S page.edit_parts "{\"postId\":$ID,\"edits\":[{\"target\":{\"path\":\"0\"},\"op\":\"replace_text\",\"text\":\"Agent text.\"}]}")
  CH=$(echo "$R" | jget "d['result']['changeId']")
  [ -n "$CH" ] && [ "$CH" != "None" ] && ok "edit_parts returns changeId ($CH)" || bad "no changeId: $R"
  check "$(api $S GET "/changes/$CH" | jget "d['changed']")" "['post:post_content']" "change lists what changed"
  R=$(api $S POST "/changes/$CH/rollback")
  check "$(echo "$R" | jget "['ok']")" "True" "rollback ok"
  check "$($WP $S post get $ID --field=post_content)" "$C" "content restored byte-identical"
  check "$(api $S GET "/changes/$CH" | jget "d['rolledBackAt'] is not None")" "True" "change marked rolled back"
  check "$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: Bearer vis-test-token-$S" http://localhost:$((PORT_BASE+S))/wp-json/visibility/v1/changes/$CH/rollback)" "409" "second rollback refused"

  # 2. SEO + title change in two requests; roll back the SEO one.
  R=$(action $S seo_meta.update "{\"postId\":$ID,\"fields\":{\"metaTitle\":\"Agent SEO title\",\"metaDescription\":\"Agent description\"}}")
  CH2=$(echo "$R" | jget "d['result']['changeId']")
  check "$(api $S GET "/posts/$ID" | jget "d['seo']['values']['metaTitle']")" "Agent SEO title" "SEO changed"
  R=$(action $S change.rollback "{\"changeId\":$CH2}")
  check "$(echo "$R" | jget "['ok']")" "True" "change.rollback action ok"
  check "$(api $S GET "/posts/$ID" | jget "list((d['seo']['values']['metaTitle'], d['seo']['values']['metaDescription']))")" "$SEO0" "SEO values restored"
  PAGE=$(curl -sL "http://localhost:$((PORT_BASE+S))/?page_id=$ID")
  grep -q 'Original description' <<<"$PAGE" && ok "front end shows the restored description" || bad "front end description not restored"
  grep -q 'Agent description' <<<"$PAGE" && bad "old agent description still on page" || ok "agent description gone from page"

  # 3. Title change, then a manual edit in WP -> rollback refused (409), nothing lost.
  R=$(api $S PATCH "/posts/$ID" '{"title":"T14 agent title"}')
  CH3=$(echo "$R" | jget "['changeId']")
  sleep 1
  $WP $S post update $ID --post_content='<!-- wp:paragraph -->
<p>Owner edit.</p>
<!-- /wp:paragraph -->' >/dev/null
  CODE=$(curl -s -o /tmp/rb.json -w '%{http_code}' -X POST -H "Authorization: Bearer vis-test-token-$S" http://localhost:$((PORT_BASE+S))/wp-json/visibility/v1/changes/$CH3/rollback)
  check "$CODE" "409" "rollback after a manual edit -> 409"
  check "$(jget "['code']" </tmp/rb.json)" "visibility_conflict" "code visibility_conflict"
  check "$($WP $S post get $ID --field=post_title)" "T14 agent title" "title untouched by the refused rollback"
  case "$($WP $S post get $ID --field=post_content)" in *"Owner edit."*) ok "owner's edit kept";; *) bad "owner's edit lost";; esac

  # 4. Draft created by Visibility: rollback trashes it.
  R=$(action $S post.create_draft '{"title":"T14 new draft"}')
  NID=$(echo "$R" | jget "d['result']['postId']"); CH4=$(echo "$R" | jget "d['result']['changeId']")
  api $S POST "/changes/$CH4/rollback" >/dev/null
  check "$($WP $S post get $NID --field=post_status)" "trash" "rolling back a created draft trashes it"
  check "$(api $S GET "/changes?postId=$ID" | jget "len(d['items'])>=4")" "True" "GET /changes?postId lists the page's changes"

  # 5. SEO change, then another change to the same post right away (same
  #    second, other items): rolling back the SEO change is refused too.
  P5=$($WP $S post create --post_type=page --post_status=publish --post_title="T14 later $RANDOM" --post_content='<!-- wp:paragraph --><p>x</p><!-- /wp:paragraph -->' --porcelain | tr -d '\r' | tail -1)
  CH5=$(action $S seo_meta.update "{\"postId\":$P5,\"fields\":{\"metaDescription\":\"first\"}}" | jget "d['result']['changeId']")
  action $S page.edit_parts "{\"postId\":$P5,\"edits\":[{\"target\":{\"path\":\"0\"},\"op\":\"replace_text\",\"text\":\"later\"}]}" >/dev/null
  check "$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: Bearer vis-test-token-$S" http://localhost:$((PORT_BASE+S))/wp-json/visibility/v1/changes/$CH5/rollback)" "409" "rollback refused after a later change to other parts of the post"

  # 6. #1006: Undo newest first on one page. Each rollback moves the modified time on (#568); Visibility's own Undos
  #    of the later changes don't count as "changed since". A real edit or a live later change still does.
  rb() { curl -s -o /tmp/rb6.json -w '%{http_code}' -X POST -H "Authorization: Bearer vis-test-token-$S" http://localhost:$((PORT_BASE+S))/wp-json/visibility/v1/changes/$1/rollback; }
  seo() { api $S GET "/posts/$1" | jget "(d['seo']['values'].get('metaTitle') or '', d['seo']['values'].get('metaDescription') or '')"; }
  chg() { action $S seo_meta.update "{\"postId\":$1,\"fields\":{$2}}" | jget "d['result']['changeId']"; }
  P6=$($WP $S post create --post_type=post --post_status=publish --post_title="T14 chain $RANDOM" --post_content='<!-- wp:paragraph --><p>x</p><!-- /wp:paragraph -->' --porcelain | tr -d '\r' | tail -1)
  S0=$(seo $P6)
  A=$(chg $P6 '"metaTitle":"First title"'); B=$(chg $P6 '"metaDescription":"Second desc"')
  check "$(rb $B)" "200" "#1006: undo B (newest)"
  check "$(rb $A)|$(seo $P6)" "200|$S0" "#1006: then undo A works, and the page is as before A"
  # Three changes, content and SEO mixed, undone C, B, A.
  A=$(chg $P6 '"metaTitle":"Chain one"')
  B=$(action $S page.edit_parts "{\"postId\":$P6,\"edits\":[{\"target\":{\"path\":\"0\"},\"op\":\"replace_text\",\"text\":\"chain two\"}]}" | jget "d['result']['changeId']")
  C=$(chg $P6 '"metaDescription":"Chain three"')
  check "$(rb $C)|$(rb $B)|$(rb $A)" "200|200|200" "#1006: a chain of three undone C, B, A"
  check "$(seo $P6)|$($WP $S post get $P6 --field=post_content | grep -c 'chain two')" "$S0|0" "#1006: page back to before the chain"
  # A while B is still live: refused.
  A=$(chg $P6 '"metaTitle":"Live one"'); B=$(chg $P6 '"metaDescription":"Live two"')
  check "$(rb $A)" "409" "#1006: undo A while B is live -> refused"
  # B undone, then an edit outside Visibility that changes nothing but the modified time: undo A refused.
  check "$(rb $B)" "200" "#1006: undo B"
  # Each Visibility write and Undo moves the modified time at least a second on (#568), so it can be a few seconds
  # ahead of the clock; a write that changes nothing inside that window can't be told apart (it loses nothing).
  # Wait until the clock has passed it, then a no-op save by someone else.
  M6=$(api $S GET "/posts/$P6" | jget "['modifiedGmt']")
  while [ "$(date -u +%s)" -le "$(date -u -d "$M6" +%s)" ]; do sleep 1; done
  $WP $S post update $P6 --post_title="$($WP $S post get $P6 --field=post_title | tr -d '\r')" >/dev/null
  check "$(rb $A)|$(jget "d.get('data',{}).get('changedSince')" </tmp/rb6.json)" "409|['post:modified']" "#1006: a write after Visibility's last Undo still counts (post:modified)"
  # B undone, then a real edit on the site: refused with the edit named.
  A=$(chg $P6 '"metaTitle":"Real one"'); B=$(chg $P6 '"metaDescription":"Real two"')
  check "$(rb $B)" "200" "#1006: undo B again"
  $WP $S post update $P6 --post_excerpt="Owner excerpt" >/dev/null
  check "$(rb $A)|$(jget "'post:post_excerpt' in d.get('data',{}).get('changedSince',[])" </tmp/rb6.json)" "409|True" "#1006: a real edit after the Undo still refuses undo A"
  # #568 kept: the same Undo sent twice at once applies once.
  A=$(chg $P6 '"metaTitle":"Twice"')
  rb $A >/tmp/rb6a & rb $A >/tmp/rb6b & wait
  check "$(cat /tmp/rb6a /tmp/rb6b | grep -o '200' | wc -l | tr -d ' ')" "1" "#1006: the same Undo sent twice at once applies once"
  $WP $S post delete $P6 --force >/dev/null

  # 7. #1006 (re-test): the newer change is a bulk alt text change (recorded for several pages at once, post id 0).
  #    Its Undo moves the page's modified time on too; it counts as Visibility's own, the same as a page Undo.
  IMG=$($WP $S eval '$f = wp_upload_dir()["path"] . "/t14-bulk-'$RANDOM'.png"; copy(ABSPATH . "vis-test-og.png", $f); $id = wp_insert_attachment(["post_mime_type" => "image/png", "post_title" => "T14 bulk", "post_status" => "inherit"], $f); update_post_meta($id, "_wp_attachment_image_alt", ""); echo $id;' | tr -d '\r' | tail -1)
  BODY7="<!-- wp:paragraph -->
<p>Intro</p>
<!-- /wp:paragraph -->

<!-- wp:image {\"id\":$IMG} -->
<figure class=\"wp-block-image\"><img src=\"http://localhost:$((PORT_BASE+S))/wp-content/uploads/x.png\" alt=\"\" class=\"wp-image-$IMG\"/></figure>
<!-- /wp:image -->"
  P7=$(printf '%s' "$BODY7" | $WP $S post create - --post_type=post --post_status=publish --post_title="T14 bulk chain $RANDOM" --porcelain | tr -d '\r' | tail -1)
  bulk() { $WP $S post meta update $IMG _wp_attachment_image_alt "" >/dev/null; action $S media.bulk_alt "{\"items\":[{\"mediaId\":$IMG,\"altText\":\"$1\"}]}" | jget "d['result']['changeId']"; }
  snap() { $WP $S eval '$p = get_post('$P7'); $m = get_post_meta('$P7'); foreach (array_keys($m) as $k) if (strpos($k, "_edit_") === 0) unset($m[$k]); ksort($m); echo md5($p->post_title . "|" . $p->post_content . "|" . $p->post_excerpt . "|" . serialize($m));' | tr -d '\r' | tail -1; }
  T0=$(snap)
  A=$(chg $P7 '"metaTitle":"Before bulk"')
  B=$(bulk "Bulk one")
  check "$($WP $S post get $P7 --field=post_content | grep -c 'alt=\"Bulk one\"')" "1" "#1006: bulk alt wrote the page"
  check "$(rb $B)|$(rb $A)" "200|200" "#1006: page change A, bulk alt B: undo B then undo A"
  check "$(snap)" "$T0" "#1006: page exactly as before A"
  # Mixed chain: seo_meta, bulk alt, content text; undone in reverse.
  A=$(chg $P7 '"metaTitle":"Mix one"'); B=$(bulk "Mix two")
  C=$(action $S page.edit_parts "{\"postId\":$P7,\"edits\":[{\"target\":{\"path\":\"0\"},\"op\":\"replace_text\",\"text\":\"Mix three\"}]}" | jget "d['result']['changeId']")
  check "$(rb $C)|$(rb $B)|$(rb $A)|$(snap)" "200|200|200|$T0" "#1006: seo_meta, bulk alt, content undone C, B, A; page as before"
  # Bulk alt first, then a page change: as before.
  A=$(bulk "First bulk"); B=$(chg $P7 '"metaTitle":"After bulk"')
  check "$(rb $B)|$(rb $A)|$(snap)" "200|200|$T0" "#1006: bulk alt first, then a page change: undo B, A"
  # Still refused: A while the bulk alt B is live.
  A=$(chg $P7 '"metaTitle":"Live bulk"'); B=$(bulk "Live bulk alt")
  check "$(rb $A)" "409" "#1006: undo A while bulk alt B is live -> refused"
  # B undone, then applied again as a new change: A refused.
  check "$(rb $B)" "200" "#1006: undo bulk alt B"
  B2=$(bulk "Again")
  check "$(rb $A)" "409" "#1006: bulk alt applied again after its Undo -> undo A refused"
  check "$(rb $B2)|$(rb $A)" "200|200" "#1006: undo that one too, then A works"
  # B undone, then a real edit / a no-op save on the site: A refused.
  A=$(chg $P7 '"metaTitle":"Edit after"'); B=$(bulk "Edit after alt")
  check "$(rb $B)" "200" "#1006: undo bulk alt B"
  $WP $S post update $P7 --post_excerpt="Owner excerpt 7" >/dev/null
  check "$(rb $A)|$(jget "'post:post_excerpt' in d.get('data',{}).get('changedSince',[])" </tmp/rb6.json)" "409|True" "#1006: a real edit after the bulk alt Undo still refuses undo A"
  $WP $S post update $P7 --post_excerpt="" >/dev/null
  A=$(chg $P7 '"metaTitle":"Noop after"'); B=$(bulk "Noop after alt")
  check "$(rb $B)" "200" "#1006: undo bulk alt B"
  M7=$(api $S GET "/posts/$P7" | jget "['modifiedGmt']")
  while [ "$(date -u +%s)" -le "$(date -u -d "$M7" +%s)" ]; do sleep 1; done
  $WP $S post update $P7 --post_title="$($WP $S post get $P7 --field=post_title | tr -d '\r')" >/dev/null
  check "$(rb $A)|$(jget "d.get('data',{}).get('changedSince')" </tmp/rb6.json)" "409|['post:modified']" "#1006: a no-op save after the bulk alt Undo still refuses undo A"
  # A bulk alt Undo that didn't touch this page doesn't count: another page shows another image.
  IMG2=$($WP $S eval '$f = wp_upload_dir()["path"] . "/t14-bulk2-'$RANDOM'.png"; copy(ABSPATH . "vis-test-og.png", $f); $id = wp_insert_attachment(["post_mime_type" => "image/png", "post_title" => "T14 bulk 2", "post_status" => "inherit"], $f); update_post_meta($id, "_wp_attachment_image_alt", ""); echo $id;' | tr -d '\r' | tail -1)
  P8=$($WP $S post create --post_type=post --post_status=publish --post_title="T14 other $RANDOM" --post_content="<!-- wp:image {\"id\":$IMG2} --><figure class=\"wp-block-image\"><img src=\"x.png\" alt=\"\" class=\"wp-image-$IMG2\"/></figure><!-- /wp:image -->" --porcelain | tr -d '\r' | tail -1)
  A=$(chg $P7 '"metaTitle":"Other page"')
  O=$(action $S media.bulk_alt "{\"items\":[{\"mediaId\":$IMG2,\"altText\":\"Other\"}]}" | jget "d['result']['changeId']")
  check "$(rb $O)|$(rb $A)" "200|200" "#1006: another page's bulk alt and its Undo don't block undo A"
  # #568 kept: the same bulk alt Undo and the page Undo sent several times at once apply once each.
  # (The refused A changes above stay on the page, so the page is compared with how it is now.)
  T1=$(snap)
  A=$(chg $P7 '"metaTitle":"Many"'); B=$(bulk "Many alt")
  for i in 1 2 3 4 5; do rb $B >/tmp/rb7-$i & done; wait
  check "$(cat /tmp/rb7-* | grep -o '200' | wc -l | tr -d ' ')" "1" "#1006: the bulk alt Undo sent 5 times at once applies once"
  for i in 1 2 3 4 5; do rb $A >/tmp/rb7-$i & done; wait
  check "$(cat /tmp/rb7-* | grep -o '200' | wc -l | tr -d ' ')|$(snap)" "1|$T1" "#1006: then undo A 5 times at once: once, page as before"
  $WP $S post delete $P7 --force >/dev/null; $WP $S post delete $P8 --force >/dev/null
  $WP $S post delete $IMG --force >/dev/null; $WP $S post delete $IMG2 --force >/dev/null
done
summary
