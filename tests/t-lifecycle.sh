#!/bin/bash
# #591: the plugin side of export / retention / deletion.
#  - Disconnect (Visibility's signed /auth/disconnect) on one network sub-site:
#    that sub-site forgets its key, the old key is refused, and the other
#    sub-site stays paired and answers.
#  - Deleting the WordPress user who connected the site clears that setting.
#  - No personal-data exporter or eraser is registered (the plugin holds no
#    personal data about users; see the readme FAQ).
#  - Uninstall (local, separate from anything in Visibility): network-wide on a
#    network, by WordPress's design; the full run is t16-uninstall.sh.
# SITE = a subdirectory multisite with sub-site /shop/ (t-multisite.sh layout),
# both sub-sites paired with test tokens. Puts everything back at the end.
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-6}; BASE="http://localhost:$((PORT_BASE+S))"
MAIN="$BASE/"; SHOP="$BASE/shop/"
Wm() { $WP $S --url="$MAIN" "$@"; }; Ws() { $WP $S --url="$SHOP" "$@"; }
TM=$(Wm option get visibility_site_token | tr -d '\r'); TS=$(Ws option get visibility_site_token | tr -d '\r')
[ -n "$TM" ] && [ -n "$TS" ] || { echo "both sub-sites must be paired"; exit 1; }
health() { curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $2" "${1}wp-json/visibility/v1/health"; }
restore() {
  Ws option update visibility_site_token "$TS" >/dev/null; Ws option update visibility_site_id test-site-${S}s >/dev/null; Ws option update visibility_project_id test-project >/dev/null
  Ws option delete visibility_require_signature >/dev/null 2>&1
}
trap restore EXIT

# 1. Disconnect /shop/ the way Visibility does (signed), the main site untouched.
check "$(health "$SHOP" "$TS") $(health "$MAIN" "$TM")" "200 200" "both sub-sites paired and answering"
R=$(python3 sign.py "${SHOP%/}" "$TS" POST /auth/disconnect '{}' --no-bearer)
check "$(echo "$R" | cut -d' ' -f1)" "200" "signed /auth/disconnect on /shop/: ok"
check "$(health "$SHOP" "$TS")" "401" "/shop/: the old key is refused after disconnect"
check "$(Ws option get visibility_site_token 2>/dev/null | tr -d '\r')" "" "/shop/: the key is gone from the site"
check "$(health "$MAIN" "$TM")" "200" "the main site is still paired and answering"
check "$(Wm option get visibility_site_token | tr -d '\r')" "$TM" "the main site's key is unchanged"
restore

# 2. A deleted WordPress user is no longer named in the plugin's settings.
U=$(Ws user create t591user t591-$RANDOM@example.org --role=administrator --porcelain | tr -d '\r' | tail -1)
P0=$(Ws option get visibility_paired_by 2>/dev/null | tr -d '\r'); D0=$(Ws option get visibility_default_author 2>/dev/null | tr -d '\r')
Ws option update visibility_paired_by "$U" >/dev/null; Ws option update visibility_default_author "$U" >/dev/null
Ws user delete "$U" --yes >/dev/null
check "$(Ws option get visibility_paired_by 2>/dev/null | tr -d '\r')" "" "deleted user: no longer named as who connected the site"
check "$(Ws option get visibility_default_author 2>/dev/null | tr -d '\r')" "$U" "deleted default author: kept as an id so the page can say it no longer exists (t-author.sh)"
[ -n "$P0" ] && Ws option update visibility_paired_by "$P0" >/dev/null
[ -n "$D0" ] && Ws option update visibility_default_author "$D0" >/dev/null

# 3. No personal-data exporter / eraser (none needed: no personal data about users).
check "$(Ws eval 'echo json_encode([array_keys(apply_filters("wp_privacy_personal_data_exporters", [])), array_keys(apply_filters("wp_privacy_personal_data_erasers", []))]);' | grep -c -i visibility)" "0" "no Visibility exporter or eraser registered"

# 4. Uninstall is local and, on a network, network-wide (WordPress deletes a plugin for the
#    whole network; a single sub-site leaves with Disconnect, section 1). The full uninstall
#    run is t16-uninstall.sh on a single site; here: its network branch covers every sub-site.
check "$(grep -c 'visibility_uninstall_network' ../agentic-seo-visibility/uninstall.php)" "2" "uninstall.php: the network branch cleans every sub-site"
check "$(grep -c "DROP TABLE IF EXISTS {\$wpdb->prefix}visibility_changes" ../agentic-seo-visibility/uninstall.php)" "1" "uninstall.php: drops the change history table of each site"
summary
