#!/bin/bash
# #569 / #738: the first page after a plugin update is complete and fast when
# another plugin's output buffer rewrites the page (cache / optimiser plugins on
# Apache mod_php). Each case: the body ends with </html>, a Content-Length (if
# sent) equals the bytes received, the page takes under 1 s with Visibility
# answering in 9 s, and the new version still reaches Visibility exactly once.
#   standins/outer-buffer-standin.php: "grow" (adds before </body>) and
#   "shrink" (drops comments and whitespace, like LiteSpeed Cache).
#   LSCACHE=1: also the real LiteSpeed Cache plugin (installed from wordpress.org
#   if missing, removed again at the end unless it was there before).
#   REPORT_VIA=rest: the delayed check-in is delivered by Visibility's next
#   authenticated call instead of WP-Cron (hosts where WP-Cron doesn't run).
cd "$(dirname "$0")"; . ./lib.sh
S=${SITE:-1}; PORT=${MOCK_PORT:-3996}; STATE=$(mktemp); U="http://localhost:$((PORT_BASE+S))"
python3 mock-api.py $PORT "$STATE" & MOCK=$!
MU=/var/www/html/wp-content/mu-plugins
cleanup() {
  kill $MOCK 2>/dev/null
  $WP $S option delete visibility_dev_api_base visibility_test_outer_buffer >/dev/null 2>&1
  $CTR exec ${CPFX}$S rm -f $MU/outer-buffer-standin.php
  [ -n "$LS_ADDED" ] && $WP $S plugin uninstall litespeed-cache --deactivate >/dev/null 2>&1
  [ -n "$LS_WAS_INACTIVE" ] && $WP $S plugin deactivate litespeed-cache >/dev/null 2>&1
  $WP $S option update visibility_installed_version "$V" >/dev/null
  $WP $S eval 'if (!wp_next_scheduled("visibility_daily_heartbeat")) wp_schedule_event(time() + 60, "daily", "visibility_daily_heartbeat");' >/dev/null
  rm -f /tmp/tvrb_page /tmp/tvrb_head
}
trap cleanup EXIT; sleep 1
$CTR cp /home/tulasinath/viswp/mu/visibility-dev.php ${CPFX}$S:$MU/visibility-dev.php
$CTR cp standins/outer-buffer-standin.php ${CPFX}$S:$MU/outer-buffer-standin.php
V=$($WP $S eval 'echo VISIBILITY_PLUGIN_VERSION;')
beats() { python3 -c "import json;print(len([h for h in json.load(open('$STATE')).get('heartbeats',[]) if h.get('pluginVersion')=='$V']))"; }
# Straight in the DB (#738 steps): WP-CLI runs init itself, so `wp option update` would do the
# check-in from the CLI and the page under test would have nothing left to report.
DB=${DBCTR:-${CPFX}db}
sql() { $CTR exec $DB mariadb -uroot -proot "wp$S" -N -e "$1"; }
installed() { sql "select option_value from wp_options where option_name='visibility_installed_version'"; }
old() {
  sql "update wp_options set option_value='2.0.0' where option_name='visibility_installed_version';
       delete from wp_options where option_name in ('_transient_visibility_version_report_try','_transient_timeout_visibility_version_report_try','_transient_visibility_version_report_call','_transient_timeout_visibility_version_report_call','visibility_version_report_lock');"
  # …and no report event left from the previous case. WP-CLI's own init would do the check-in,
  # so hold it off with the once-a-minute marker first, then clear the marker again.
  sql "insert into wp_options (option_name, option_value, autoload) values ('_transient_visibility_version_report_try','1','off') on duplicate key update option_value='1'"
  $WP $S cron event delete visibility_report_version >/dev/null 2>&1
  sql "delete from wp_options where option_name in ('_transient_visibility_version_report_try','_transient_timeout_visibility_version_report_try')"
  python3 - "$STATE" <<'PY'
import json,sys; s=json.load(open(sys.argv[1])); s["heartbeats"]=[]; json.dump(s,open(sys.argv[1],"w"))
PY
}
$WP $S option update visibility_last_tick "{\"at\":$(date +%s),\"via\":\"web\"}" --format=json >/dev/null
$WP $S cron event unschedule visibility_daily_heartbeat >/dev/null 2>&1
$WP $S option update visibility_dev_api_base "http://host.docker.internal:$PORT" >/dev/null

# One page load: time, Content-Length, bytes, ends with </html>.
page() {
  local t; t=$(curl -s -D /tmp/tvrb_head -o /tmp/tvrb_page -w '%{time_total}' "$U/$1")
  CL=$(tr -d '\r' < /tmp/tvrb_head | awk 'tolower($1)=="content-length:"{print $2}' | tail -1)
  BYTES=$(wc -c < /tmp/tvrb_page | tr -d ' ')
  # Ends with </html>; a cache plugin's own trailing comment after it (LiteSpeed Cache adds one) is allowed.
  ENDS=$(tail -c 400 /tmp/tvrb_page | tr -d '\n' | sed -E 's/(<!--[^>]*-->[[:space:]]*)+$//' | grep -qE '</html>[[:space:]]*$' && echo 1 || echo 0)
  T=$t
}
fast() { python3 -c "import sys; sys.exit(0 if float('$1') < 1.0 else 1)"; }

# What delivers the check-in after a page that couldn't be closed early: a WP-Cron event
# (WordPress runs it in a background request; this rig's loopback can't reach Apache, so it
# is run the way a system cron does) and, on hosts with no working WP-Cron, Visibility's next
# authenticated call. REPORT_VIA=cron|rest picks one; default: the page itself, then cron.
report_later() {
  for _ in 1 2 3; do
    curl -s -o /dev/null "$U/?vis=$RANDOM"; sleep 2; [ "$(installed)" = "$V" ] && return
    if [ "${REPORT_VIA:-cron}" = rest ]; then api $S GET /health >/dev/null
    else $WP $S cron event run visibility_report_version >/dev/null 2>&1; fi   # only this event: the daily heartbeat also sends the version
    sleep 2; [ "$(installed)" = "$V" ] && return
  done
}

# A: plugin-made output buffer around the page, Visibility answering in 9 s.
run_case() { # name, buffer mode (grow|shrink|''), extra check label
  local name=$1
  $WP $S option update visibility_test_outer_buffer "$2" >/dev/null
  echo '{"delay":9}' > "$STATE"
  page "?vis=$RANDOM"; local base=$BYTES
  old
  page "?vis=$RANDOM"
  fast "$T" && ok "$name: first page after the update in ${T}s (Visibility answers in 9 s)" || bad "$name: first page waited ${T}s"
  check "$ENDS" "1" "$name: the page is complete (ends with </html>)"
  if [ -n "$CL" ]; then check "$CL" "$BYTES" "$name: Content-Length equals the bytes received ($BYTES)"; else ok "$name: no Content-Length; $BYTES bytes received"; fi
  [ "$2" = grow ] && { tail -c 400 /tmp/tvrb_page | grep -q 'optimiser:' && ok "$name: the other plugin's addition is kept" || bad "$name: the other plugin's addition is missing"; }
  # With another plugin's buffer the check-in can't follow the page: it is left to WP-Cron.
  local sched; sched=$(sql "select count(*) from wp_options where option_name='cron' and option_value like '%visibility_report_version%'")
  if [ -n "$2" ]; then check "$sched" "1" "$name: the check-in is handed to WP-Cron"; else check "$sched" "0" "$name: the check-in runs after the page (nothing scheduled)"; fi
  # The 9 s check-in gave up after 3 s (not counted as reported); the mock records it when its
  # sleep ends, so wait that out and count only what arrives once Visibility answers normally.
  sleep 10
  check "$(installed)" "2.0.0" "$name: the check-in that timed out is not counted as reported"
  echo '{}' > "$STATE"
  sql "delete from wp_options where option_name in ('_transient_visibility_version_report_try','_transient_timeout_visibility_version_report_try')"
  report_later
  check "$(installed)" "$V" "$name: the new version is marked as reported once it got through"
  check "$(beats)" "1" "$name: exactly one check-in with the new version"
  curl -s -o /dev/null "$U/?vis=$RANDOM"; sleep 1
  check "$(beats)" "1" "$name: not repeated"
  echo '{}' > "$STATE"
}

run_case "grow buffer" grow
run_case "shrink buffer" shrink
run_case "no other buffer" ""

# B: the same on Visibility answering in 2 s, with each buffer: complete and fast.
for mode in grow shrink; do
  $WP $S option update visibility_test_outer_buffer "$mode" >/dev/null
  echo '{"delay":2}' > "$STATE"; old
  page "?vis=$RANDOM"
  fast "$T" && ok "$mode buffer, Visibility in 2 s: ${T}s" || bad "$mode buffer, Visibility in 2 s: waited ${T}s"
  check "$ENDS" "1" "$mode buffer, Visibility in 2 s: complete"
  [ -n "$CL" ] && check "$CL" "$BYTES" "$mode buffer, Visibility in 2 s: Content-Length matches"
  sleep 3; report_later
  check "$(installed)" "$V" "$mode buffer, Visibility in 2 s: the new version reported"
  check "$(beats)" "1" "$mode buffer, Visibility in 2 s: exactly one check-in"
done
$WP $S option update visibility_test_outer_buffer "" >/dev/null
echo '{}' > "$STATE"

# C: the real LiteSpeed Cache (LSCACHE=1).
if [ "${LSCACHE:-0}" = 1 ]; then
  if $WP $S plugin is-installed litespeed-cache; then
    $WP $S plugin is-active litespeed-cache || { LS_WAS_INACTIVE=1; $WP $S plugin activate litespeed-cache >/dev/null; }
  else
    $WP $S plugin install litespeed-cache --activate >/dev/null 2>&1 && LS_ADDED=1
  fi
  if $WP $S plugin is-active litespeed-cache; then
    echo '{"delay":9}' > "$STATE"; old
    page "?vis=$RANDOM"
    fast "$T" && ok "LiteSpeed Cache: first page after the update in ${T}s (Visibility answers in 9 s)" || bad "LiteSpeed Cache: first page waited ${T}s"
    check "$ENDS" "1" "LiteSpeed Cache: the page is complete"
    if [ -n "$CL" ]; then check "$CL" "$BYTES" "LiteSpeed Cache: Content-Length equals the bytes received ($BYTES)"; else ok "LiteSpeed Cache: no Content-Length; $BYTES bytes received"; fi
    sleep 10; echo '{}' > "$STATE"; sql "delete from wp_options where option_name in ('_transient_visibility_version_report_try','_transient_timeout_visibility_version_report_try')"
    report_later
    check "$(installed)" "$V" "LiteSpeed Cache: the new version is reported once it got through"
  else
    bad "LiteSpeed Cache couldn't be installed/activated here"
  fi
fi
summary
