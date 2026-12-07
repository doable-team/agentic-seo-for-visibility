#!/bin/bash
# #990: an image's title, caption and description are scrubbed (emails, phone numbers, IPs) in every media record sent
# to Visibility: GET /media?missingAlt=1, GET /media?id=, and the post summary (#927). Undo (the plugin's saved copy)
# still puts the real values back.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}
api $S POST /events/site-config-changed '{"controls":null,"allowPublish":true,"disabled":false}' >/dev/null
N=$RANDOM
ID=$($WP $S eval '
$f = wp_upload_dir()["path"] . "/priv-'"$N"'.png"; copy(ABSPATH . "vis-test-og.png", $f);
$id = wp_insert_attachment(["post_mime_type" => "image/png", "post_title" => "John Smith 98765 43210 john.qa990@example.org",
  "post_excerpt" => "John at 10 Downing St, ring 07911 123456", "post_content" => "john.qa990@example.org from ::ffff:192.0.2.1", "post_status" => "inherit"], $f);
update_post_meta($id, "_wp_attachment_image_alt", "");
echo $id;' | tr -d '\r' | tail -1)
leaks() { echo "$1" | grep -oE 'john\.qa990@example\.org|98765 43210|07911 123456|192\.0\.2\.1' | sort -u | tr '\n' ' '; }

R=$(api $S GET "/media?missingAlt=1&per_page=100")
ITEM=$(echo "$R" | python3 -c "import json,sys; d=json.load(sys.stdin); print(json.dumps([i for i in d['items'] if i['id']==$ID]))")
check "$(echo "$ITEM" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')" "1" "#990: the image is in the missing-alt list"
check "$(leaks "$ITEM")" "" "#990: GET /media?missingAlt=1 sends no email, phone or IP in title / caption / description"
check "$(echo "$ITEM" | jget "d[0]['title']")" "John Smith [phone] [email]" "#990: missing-alt title scrubbed, the rest kept"
check "$(echo "$ITEM" | jget "d[0]['caption']")" "John at 10 Downing St, ring [phone]" "#990: missing-alt caption scrubbed"
check "$(echo "$ITEM" | jget "d[0]['description']")" "[email] from [ip]" "#990: missing-alt description scrubbed"

R=$(api $S GET "/media?id=$ID")
check "$(leaks "$R")" "" "#990: GET /media?id= sends no email, phone or IP"

# A change and its undo: the real title comes back (the plugin's own saved copy).
C=$(action $S media.bulk_alt "{\"items\":[{\"mediaId\":$ID,\"altText\":\"A test image\",\"title\":\"New title\"}]}")
CID=$(echo "$C" | jget "d['result']['changeId']")
check "$($WP $S post get $ID --field=post_title | tr -d '\r')" "New title" "#990: bulk_alt changed the title"
action $S change.rollback "{\"changeId\":$CID}" >/dev/null
check "$($WP $S post get $ID --field=post_title | tr -d '\r')" "John Smith 98765 43210 john.qa990@example.org" "#990: undo puts the real title back (not the scrubbed copy)"
$WP $S post delete $ID --force >/dev/null
summary
