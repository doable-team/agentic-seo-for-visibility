#!/bin/bash
# #590: a routine read sends only what SEO work needs. With synthetic personal
# data in unrelated post meta, a custom field, the featured image's description
# and a meta key the profile samples:
#  - GET /posts/{id} (default) has no `meta` list at all, and the featured image
#    has no description or source address;
#  - include=meta names every setting, but a value only for a key the owner lets
#    agents change; personal ones say so;
#  - a registered field that holds personal data is withheld, page content kept;
#  - GET /profile keeps a sample only for a key agents may change, an SEO key or a
#    registered (show_in_rest) key; every other key, including the 4 Dec re-test's
#    internal_notes / crm_ref / ipv6_seen / visitor_name, is listed without one;
#  - the media library's own read (GET /media?id=) still has every field;
#  - an allowed targeted edit (meta.update) still reads its value, applies, and
#    rolls back.
# SITE=N for a single site; SITE=6 SUB=/shop/ for a network sub-site.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}; SUB=${SUB:-/}; BASE="http://localhost:$((PORT_BASE+S))"; URL="$BASE${SUB%/}/"
W() { $WP $S --url="$URL" "$@"; }
TOK=$(W option get visibility_site_token | tr -d '\r')
[ -n "$TOK" ] || { echo "site $S$SUB is not paired (visibility_site_token)"; exit 1; }
call() { # call <METHOD> <path> [json]
  if [ -n "$3" ]; then curl -s -X "$1" -H "Authorization: Bearer $TOK" -H 'Content-Type: application/json' --data "$3" "${URL}wp-json/visibility/v1$2"
  else curl -s -X "$1" -H "Authorization: Bearer $TOK" "${URL}wp-json/visibility/v1$2"; fi
}
EMAIL="jane.doe+t590@example.org"; PHONE="+44 20 7946 0958"; IP="203.0.113.42"
CTRL0=$(W option get visibility_controls --format=json 2>/dev/null)
cleanup() {
  [ -n "$P" ] && W post delete "$P" --force >/dev/null 2>&1
  [ -n "$M" ] && W post delete "$M" --force >/dev/null 2>&1
  [ -n "$P" ] && W post meta delete "$P" team_contact >/dev/null 2>&1
  if [ -n "$CTRL0" ] && [ "$CTRL0" != "false" ]; then W option update visibility_controls "$CTRL0" --format=json >/dev/null; else W option delete visibility_controls >/dev/null 2>&1; fi
  W transient delete visibility_site_profile >/dev/null 2>&1
}
trap cleanup EXIT

# A published post with an allowed setting, unrelated personal settings, a featured image.
P=$(W post create --post_status=publish --post_title="T590 pricing" --post_content="<!-- wp:paragraph --><p>Our prices.</p><!-- /wp:paragraph -->" --porcelain | tr -d '\r' | tail -1)
W post meta update "$P" hero_subtitle "Old subtitle" >/dev/null
W post meta update "$P" contact_email "$EMAIL" >/dev/null
W post meta update "$P" lead_notes "Call back on $PHONE" >/dev/null
W post meta update "$P" last_editor_ip "$IP" >/dev/null
W post meta update "$P" reading_time "4 min" >/dev/null
# #590, the 4 Dec re-test: values no word list catches.
W post meta update "$P" internal_notes "Call 555-123-4567 re refund; lives at 12 Baker Street" >/dev/null
W post meta update "$P" crm_ref "CUST-77" >/dev/null
W post meta update "$P" ipv6_seen "2001:db8::1" >/dev/null
W post meta update "$P" visitor_name "John Smith" >/dev/null
# #927: a key registered for the editor (show_in_rest) holding personal data; a two-group mobile; an IPv4-mapped IPv6.
W eval 'register_post_meta("post", "team_contact", ["show_in_rest" => true, "single" => true, "type" => "string"]);' >/dev/null 2>&1
W post meta update "$P" team_contact "Jane Doe, 12 Baker Street, London, call 555.123.4567" >/dev/null
M=$(W post create --post_type=attachment --post_status=inherit --post_mime_type=image/png --post_title="T590 chart, call 98765 43210" --post_excerpt="Jane at the front desk, call 07911 123456 or $EMAIL" --post_content="Taken by Jane, $EMAIL" --post_parent="$P" --porcelain | tr -d '\r' | tail -1)
W post meta update "$M" _wp_attachment_image_alt "A chart" >/dev/null
W post meta update "$M" _visibility_source_url "https://private.example/raw/a.png" >/dev/null
W post meta update "$P" _thumbnail_id "$M" >/dev/null
# Owner controls: agents may change hero_subtitle only.
W option update visibility_controls '{"actions":["create_drafts","edit_content","edit_meta","edit_fields"],"postTypes":["post","page"],"lockedPostIds":[],"fieldAllowlist":["meta:hero_subtitle"],"anyPostMeta":false}' --format=json >/dev/null

leak() { python3 -c "import sys; s=sys.stdin.read(); print([x for x in sys.argv[1:] if x in s])" "$EMAIL" "$PHONE" "$IP" "private.example" "555-123-4567" "Baker Street" "CUST-77" "2001:db8::1" "John Smith"; }

# 1. Default read: no meta list, slim featured image.
D=$(call GET "/posts/$P")
check "$(echo "$D" | jget "'meta' in d")" "False" "default read: no list of post settings"
check "$(echo "$D" | jget "sorted(d['featuredMedia'].keys())")" "['altText', 'caption', 'filename', 'height', 'id', 'mediaId', 'mimeType', 'slug', 'title', 'url', 'width']" "default read: featured image without description, source address, parent or date"
check "$(echo "$D" | leak)" "[]" "default read: no personal data"
# #927: the featured image's caption and title in the summary are scrubbed.
check "$(echo "$D" | jget "d['featuredMedia']['caption']")" "Jane at the front desk, call [phone] or [email]" "#927: featured image caption scrubbed in the summary"
check "$(echo "$D" | jget "d['featuredMedia']['title']")" "T590 chart, call [phone]" "#927: featured image title scrubbed (two-group mobile)"

# 2. include=meta: names everything, values only where allowed.
F=$(call GET "/posts/$P?include=meta")
val() { echo "$F" | jget "list(m['value'] for m in d['meta'] if m['key']=='$1')[0]"; }
check "$(val hero_subtitle)" "Old subtitle" "include=meta: the allowed setting has its value"
check "$(val contact_email)" "(not shared: personal data)" "include=meta: contact_email named, value withheld (personal)"
check "$(val lead_notes)" "(not shared: personal data)" "include=meta: a value holding a phone number is withheld (personal)"
check "$(val reading_time)" "(not shared: agents may not change this)" "include=meta: an unrelated setting is named, value withheld"
check "$(echo "$F" | jget "list(m.get('withheld', False) for m in d['meta'] if m['key']=='contact_email')[0]")" "True" "include=meta: marked withheld"
check "$(echo "$F" | leak)" "[]" "include=meta: no personal data"

# 3. Profile: personal samples dropped.
W transient delete visibility_site_profile >/dev/null 2>&1
R=$(call GET /profile)
samp() { echo "$R" | jget "list(m['sample'] for m in d['postMeta'] if m['key']=='$1')"; }
check "$(samp hero_subtitle)" "['Old subtitle']" "profile: the allowed key keeps its sample"
check "$(samp reading_time)" "[None]" "profile: a key agents may not change is listed without a sample"
check "$(echo "$R" | jget "list(m['sample'] for m in d['postMeta'] if m['key'] in ('contact_email','lead_notes','last_editor_ip'))")" "[None, None, None]" "profile: personal samples dropped"
check "$(echo "$R" | jget "sorted((m['key'], m['sample']) for m in d['postMeta'] if m['key'] in ('internal_notes','crm_ref','ipv6_seen','visitor_name'))")" "[('crm_ref', None), ('internal_notes', None), ('ipv6_seen', None), ('visitor_name', None)]" "profile: the 4 Dec re-test keys are named, without samples"
check "$(echo "$R" | leak)" "[]" "profile: no personal data"
# #927: a registered key keeps no sample when its value looks personal (dropped, not scrubbed).
check "$(samp team_contact)" "[None]" "#927: a show_in_rest key's personal-looking value has no sample"
check "$(echo "$R" | python3 -c "import sys; s=sys.stdin.read(); print(['Jane Doe' in s, 'Baker Street' in s])")" "[False, False]" "#927: the profile holds no name or street"
# #927: the plugin's scrub catches a two-group mobile and ::ffff:192.0.2.1 whole; ordinary numbers stay.
check "$(W eval 'echo Visibility_Privacy::scrub("call 98765 43210 from ::ffff:192.0.2.1");' | tr -d '\r')" "call [phone] from [ip]" "#927: scrub: two-group mobile and IPv4-mapped IPv6"
check "$(W eval 'echo Visibility_Privacy::scrub("Price 12345 67890, year 2026 2027, v2.1.3, ids 51234 51235");' | tr -d '\r')" "Price 12345 67890, year 2026 2027, v2.1.3, ids 51234 51235" "#927: scrub leaves ordinary numbers"

# 4. The media library's own read still has every field (the alt-text job uses it).
G=$(call GET "/media?id=$M")
check "$(echo "$G" | jget "'description' in d['items'][0] and 'sourceUrl' in d['items'][0]")" "True" "GET /media: the library's own read keeps every field"

# 5. A permitted targeted edit: meta.update on hero_subtitle, then roll back.
act() { local rid="t590-$RANDOM$RANDOM"; call POST /events/action-approved "{\"requestId\":\"$rid\",\"actionType\":\"$1\",\"actionPayload\":$2}"; }
A=$(act meta.update "{\"postId\":$P,\"meta\":{\"hero_subtitle\":\"New subtitle\"}}")
check "$(echo "$A" | jget "(d['ok'], d['result']['before'], d['result']['after'])")" "(True, {'hero_subtitle': 'Old subtitle'}, {'hero_subtitle': 'New subtitle'})" "allowed edit: applied, before → after"
CH=$(echo "$A" | jget "d['result']['changeId']")
check "$(call POST "/changes/$CH/rollback" '{}' | jget "d['ok']")" "True" "allowed edit: rolled back"
check "$(W post meta get "$P" hero_subtitle | tr -d '\r')" "Old subtitle" "allowed edit: the old value is back"
B=$(act meta.update "{\"postId\":$P,\"meta\":{\"contact_email\":\"x@example.org\"}}")
check "$(echo "$B" | jget "d['ok']")" "False" "a setting the owner didn't allow is still refused"
check "$(echo "$B" | leak)" "[]" "the refusal names no personal data"
summary
