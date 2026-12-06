#!/bin/bash
# #470 (2.1.1): post.update_terms adds / removes / replaces categories and tags on
# an existing post (rolled back with its change), term.create makes a new one
# (undone by deleting it while unused); owner controls and locked pages apply.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}
for o in visibility_controls visibility_allow_publish visibility_disabled visibility_paused_wp; do $WP $S option delete $o >/dev/null 2>&1; done
P=$($WP $S post create --post_status=publish --post_title="Terms $RANDOM" --porcelain | tr -d '\r' | tail -1)
A=$($WP $S term create category "Terms A $RANDOM" --porcelain | tr -d '\r' | tail -1)
B=$($WP $S term create category "Terms B $RANDOM" --porcelain | tr -d '\r' | tail -1)
$WP $S post term set $P category $A --by=id >/dev/null
cats() { $WP $S post term list $P category --field=term_id | tr -d '\r' | sort -n | tr '\n' ' ' | sed 's/ $//'; }

R=$(action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"category\",\"add\":[$B],\"remove\":[$A]}")
check "$(echo "$R" | jget "['ok']")" "True" "swap category ok"
check "$(cats)" "$B" "post now in B only"
check "$(echo "$R" | jget "str([t['id'] for t in d['result']['before']])")" "[$A]" "result has before"
CID=$(echo "$R" | jget "d['result']['changeId']")
R=$(action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"category\",\"add\":[99999999]}")
check "$(echo "$R" | jget "d.get('errorCode')")" "not_found" "unknown term id refused"
R=$(action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"genre\",\"add\":[$A]}")
check "$(echo "$R" | jget "d.get('errorCode')")" "invalid" "unknown taxonomy refused"
R=$(action $S change.rollback "{\"changeId\":$CID}")
check "$(echo "$R" | jget "['ok']")" "True" "undo the swap"
check "$(cats)" "$A" "post back in A only"

# term.create + undo
N="Brand new $RANDOM"
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"$N\",\"parentId\":$A}")
check "$(echo "$R" | jget "['ok']")" "True" "term.create ok"
T=$(echo "$R" | jget "d['result']['termId']"); TC=$(echo "$R" | jget "d['result']['changeId']")
check "$($WP $S term get category $T --field=parent | tr -d '\r')" "$A" "created under its parent"
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"$N\",\"parentId\":$A}")
check "$(echo "$R" | jget "d.get('errorCode')")" "exists" "same name again refused"
R=$(action $S term.create "{\"taxonomy\":\"post_tag\",\"name\":\"x\",\"parentId\":$A}")
check "$(echo "$R" | jget "d.get('errorCode')")" "invalid" "tag with a parent refused"
R=$(action $S change.rollback "{\"changeId\":$TC}")
check "$(echo "$R" | jget "['ok']")" "True" "undo term.create"
check "$($WP $S term get category $T --field=term_id 2>/dev/null | tr -d '\r')" "" "term deleted"
# Undo refused once a post uses it.
R=$(action $S term.create "{\"taxonomy\":\"post_tag\",\"name\":\"Used $RANDOM\"}"); T2=$(echo "$R" | jget "d['result']['termId']"); TC2=$(echo "$R" | jget "d['result']['changeId']")
action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"post_tag\",\"add\":[$T2]}" >/dev/null
R=$(action $S change.rollback "{\"changeId\":$TC2}")
check "$(echo "$R" | jget "d.get('errorCode')")" "conflict" "undo refused while a post uses the new tag"

# #920: a description in basic HTML (what the app sends after converting markdown) is stored as sent on term.create and
# term.update; a script is still removed. Undo of term.update puts the old description back.
D='<h2>About</h2><p>Guides on <strong>SEO</strong> and <a href="https://example.com">links</a>.</p><ul><li>one</li><li>two</li></ul>'
DJ=$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$D")
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"Desc $RANDOM\",\"description\":$DJ}")
T3=$(echo "$R" | jget "d['result']['termId']")
check "$($WP $S term get category $T3 --field=description | tr -d '\r')" "$D" "#920: term.create keeps the description's HTML (headings, bold, links, lists)"
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"Desc js $RANDOM\",\"description\":\"<p>ok</p><script>alert(1)</script>\"}")
T4=$(echo "$R" | jget "d['result']['termId']")
check "$($WP $S term get category $T4 --field=description | tr -d '\r')" "<p>ok</p>alert(1)" "#920: term.create still removes a script"
$WP $S term update category $A --description="Old text" >/dev/null
R=$(action $S term.update "{\"termId\":$A,\"taxonomy\":\"category\",\"fields\":{\"description\":$DJ}}")
check "$($WP $S term get category $A --field=description | tr -d '\r')" "$D" "#920: term.update keeps the same HTML"
$WP $S term delete category $T3 >/dev/null; $WP $S term delete category $T4 >/dev/null

# Owner controls.
api $S POST /events/site-config-changed "{\"controls\":{\"actions\":[\"create_drafts\"],\"postTypes\":[\"post\",\"page\"],\"lockedPostIds\":[],\"fieldAllowlist\":[]}}" >/dev/null
R=$(action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"category\",\"add\":[$A]}")
check "$(echo "$R" | jget "d.get('errorCode')")" "not_allowed" "edit meta tags off: update_terms refused"
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"Nope $RANDOM\"}")
check "$(echo "$R" | jget "d.get('errorCode')")" "not_allowed" "edit meta tags off: term.create refused"
api $S POST /events/site-config-changed "{\"controls\":{\"actions\":[\"edit_meta\"],\"postTypes\":[\"post\",\"page\"],\"lockedPostIds\":[$P],\"fieldAllowlist\":[]}}" >/dev/null
R=$(action $S post.update_terms "{\"postId\":$P,\"taxonomy\":\"category\",\"add\":[$A]}")
check "$(echo "$R" | jget "d.get('errorCode')")" "locked" "locked post refused"
api $S POST /events/site-config-changed "{\"controls\":{\"actions\":[\"edit_meta\"],\"postTypes\":[\"page\"],\"lockedPostIds\":[],\"fieldAllowlist\":[]}}" >/dev/null
R=$(action $S term.create "{\"taxonomy\":\"category\",\"name\":\"Nope $RANDOM\"}")
check "$(echo "$R" | jget "d.get('errorCode')")" "not_allowed" "posts not allowed: blog category create refused"
api $S POST /events/site-config-changed '{"controls":null}' >/dev/null
check "$(api $S GET /capabilities | jget "'terms.assign' in d['features'] and 'terms.create' in d['features']")" "True" "features list terms.assign and terms.create"
# #563: POST / PATCH /posts with category or tag ids that don't exist report them.
CAT=$($WP $S term create category "t563 cat $RANDOM" --porcelain | tr -d '\r' | tail -1)
R=$(api $S POST /posts "{\"title\":\"t563 $RANDOM\",\"content\":\"<p>x</p>\",\"categories\":[$CAT,999999],\"tags\":[888888,\"t563-tag\"]}")
check "$(echo "$R" | jget "(d.get('categoriesNotFound'), d.get('tagsNotFound'), [c['id'] for c in d['categories']] == [$CAT], [t['name'] for t in d['tags']])")" "([999999], [888888], True, ['t563-tag'])" "POST /posts: unknown category and tag ids reported, the real ones set"
P=$(echo "$R" | jget "['id']")
R=$(api $S PATCH /posts/$P '{"categories":[777777]}')
check "$(echo "$R" | jget "d.get('categoriesNotFound')")" "[777777]" "PATCH /posts: unknown category id reported"
R=$(api $S PATCH /posts/$P "{\"categories\":[$CAT]}")
check "$(echo "$R" | jget "'categoriesNotFound' in d")" "False" "no key when every id exists"
$WP $S post delete $P --force >/dev/null; $WP $S term delete category $CAT >/dev/null
summary
