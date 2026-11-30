#!/bin/bash
# #589: what the plugin shares with Visibility is said before pairing and while
# connected, with Visibility's privacy policy link; WordPress's Privacy Policy
# Guide gets the suggested text (the site's own policy page is never changed);
# and a trace of the plugin's real calls to Visibility (mock-api.py) matches the
# disclosure: the pair and heartbeat bodies have exactly the documented fields,
# and no secret (the site key) is written into the trace.
# SITE=N for a single site; SITE=6 SUB=/shop/ for a network sub-site (t-multisite.sh layout).
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}; SUB=${SUB:-/}; PORT=${MOCK_PORT:-3993}; STATE=$(mktemp)
BASE="http://localhost:$((PORT_BASE+S))"; U="$BASE${SUB%/}"; URL="$U/"
W() { $WP $S --url="$URL" "$@"; }
python3 mock-api.py $PORT "$STATE" & MOCK=$!
# The site's own pairing is saved and put back at the end (the test pairs it with a mock).
KEEP="visibility_site_token visibility_project_id visibility_project_name visibility_company_id visibility_company_name visibility_site_id visibility_paired_at visibility_require_signature visibility_last_seen_at"
declare -A SAVED
for k in $KEEP; do SAVED[$k]=$(W option get "$k" 2>/dev/null | tr -d '\r'); done
# Test sites are plain http; pairing refuses that unless VISIBILITY_ALLOW_HTTP is set (#565).
HAD_HTTP=$($WP $S config has VISIBILITY_ALLOW_HTTP >/dev/null 2>&1 && echo 1)
[ -z "$HAD_HTTP" ] && $WP $S config set VISIBILITY_ALLOW_HTTP true --raw >/dev/null
cleanup() {
  kill $MOCK 2>/dev/null
  [ -z "$HAD_HTTP" ] && $WP $S config delete VISIBILITY_ALLOW_HTTP >/dev/null 2>&1
  W option delete visibility_dev_api_base >/dev/null 2>&1
  for k in $KEEP; do if [ -n "${SAVED[$k]}" ]; then W option update "$k" "${SAVED[$k]}" >/dev/null; else W option delete "$k" >/dev/null 2>&1; fi; done
  rm -f "$STATE" /tmp/tpriv_*
}
trap cleanup EXIT; sleep 1
$CTR cp /home/tulasinath/viswp/mu/visibility-dev.php ${CPFX}$S:/var/www/html/wp-content/mu-plugins/visibility-dev.php
W option update visibility_dev_api_base "http://host.docker.internal:$PORT" >/dev/null

# Logged-in admin page as HTML (no browser needed: the screen is server-rendered).
admin_page() { # admin_page <path> -> stdout
  W eval '
    wp_set_current_user(1);
    set_current_screen("toplevel_page_visibility");
    $_GET["page"] = "visibility";
    ob_start();
    (new Visibility_Settings())->render();
    echo ob_get_clean();' 2>/dev/null
}
has() { grep -q -- "$2" <<<"$1" && echo yes || echo no; }

# 1. Not paired: the disclosure and the policy link come before the code field.
W option delete visibility_site_token >/dev/null 2>&1
P=$(admin_page)
check "$(has "$P" 'Connecting sends this site to Visibility')" "yes" "not paired: the disclosure is shown"
check "$(has "$P" 'https://app.visibility.so/privacy')" "yes" "not paired: links Visibility's privacy policy"
check "$(python3 -c "import sys; s=sys.stdin.read(); a=s.find('Connecting sends this site'); b=s.find('visibility_pairing_code'); print('yes' if 0 <= a < b else 'no')" <<<"$P")" "yes" "the disclosure comes before the pairing-code field"
check "$(has "$P" 'support@visibility.so')" "yes" "says where to ask for a copy or deletion"

# 2. Pair through the real code path (mock Visibility), then trace the traffic.
echo '{"pair":{"siteToken":"tok-'"$RANDOM$RANDOM"'","projectId":"p-1","projectName":"Test project","companyId":"c-1","companyName":"Test company","siteId":"test-site-'"$S"'"},"heartbeat":{"siteId":"test-site-'"$S"'"}}' > "$STATE"
W eval 'var_export(Visibility_Client::pair("VIS-TEST-01"));' >/dev/null 2>&1
W eval 'Visibility_Client::heartbeat();' >/dev/null 2>&1
python3 - "$STATE" "$URL" <<'PY' > /tmp/tpriv_trace
import json, sys
s = json.load(open(sys.argv[1]))
pair = (s.get("pairs") or [{}])[-1]; beat = (s.get("heartbeats") or [{}])[-1]
print("pair", sorted(pair))
print("pairSite", pair.get("siteUrl") == sys.argv[2])
print("beat", sorted(beat))
print("auth", s.get("heartbeatAuth", "")[:7])
PY
check "$(sed -n 1p /tmp/tpriv_trace)" "pair ['code', 'pluginVersion', 'siteName', 'siteUrl', 'wpVersion']" "pairing sends exactly: code, site address and name, WordPress and plugin versions"
check "$(sed -n 2p /tmp/tpriv_trace)" "pairSite True" "pairing sends this site's own address ($URL)"
check "$(sed -n 3p /tmp/tpriv_trace)" "beat ['paused', 'pausedBy', 'pluginVersion']" "heartbeat sends exactly: plugin version, paused, pausedBy"
check "$(sed -n 4p /tmp/tpriv_trace)" "auth Bearer " "the key travels only in the Authorization header"
TOK=$(W option get visibility_site_token | tr -d '\r')
check "$(grep -c -- "$TOK" /tmp/tpriv_trace)" "0" "the trace written here contains no key"

# 3. Connected: the disclosure, the link and what disconnect / delete mean.
P=$(admin_page)
check "$(has "$P" 'This site is connected to Visibility')" "yes" "connected: the disclosure is shown"
check "$(has "$P" 'https://app.visibility.so/privacy')" "yes" "connected: links Visibility's privacy policy"
check "$(has "$P" 'Delete the plugin: removes its key')" "yes" "connected: explains disconnect vs delete the plugin vs delete data in Visibility"
check "$(has "$P" "$TOK")" "no" "the key is never printed on the page"

# 4. WordPress's Privacy Policy Guide (Settings › Privacy › Policy Guide), as a logged-in admin sees it.
POLICY_ID=$(W option get wp_page_for_privacy_policy | tr -d '\r')
BEFORE=$( [ "${POLICY_ID:-0}" != "0" ] && W post get "$POLICY_ID" --field=post_content | md5sum )
JAR=$(mktemp /tmp/tpriv_jar.XXXX)
curl -s -c "$JAR" -b "$JAR" -o /dev/null "$U/wp-login.php"
curl -s -c "$JAR" -b "$JAR" -o /dev/null --data-urlencode log=admin --data-urlencode pwd=admin --data-urlencode testcookie=1 -d "redirect_to=$U/wp-admin/" "$U/wp-login.php"
G=$(curl -s -b "$JAR" "$U/wp-admin/privacy-policy-guide.php")
check "$(has "$G" 'Agentic SEO for Visibility')" "yes" "Privacy Policy Guide lists the plugin"
check "$(has "$G" 'Suggested text:')" "yes" "it is marked as suggested text"
check "$(has "$G" 'https://app.visibility.so/privacy')" "yes" "it links Visibility's privacy policy"
check "$(has "$G" 'does not send visitors')" "yes" "it says visitors' data is not sent"
check "$(has "$G" 'each site connects separately')" "yes" "it explains multisite (each site connects separately)"
AFTER=$( [ "${POLICY_ID:-0}" != "0" ] && W post get "$POLICY_ID" --field=post_content | md5sum )
check "$AFTER" "$BEFORE" "the site's own privacy policy page is unchanged"

summary
