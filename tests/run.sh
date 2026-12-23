#!/bin/sh
# Runs the real watch.sh against a pretend phone. usage: tests/run.sh [shell]
# Each scenario plays network events and checks whether wireless debugging is on.
SH=${1:-sh}
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$(mktemp -d)
A=aa:aa:aa:aa:aa:01 B=aa:aa:aa:aa:aa:02 X=cc:cc:cc:cc:cc:03
UP='30: wlan0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP'
DORMANT='30: wlan0: <NO-CARRIER,BROADCAST,MULTICAST,UP> mtu 1500 qdisc mq state DORMANT'
ADDR='30: wlan0    inet 192.168.1.5/24 brd 192.168.1.255 scope global wlan0'
GONE='Deleted 30: wlan0    inet 192.168.1.5/24 brd 192.168.1.255 scope global wlan0'

phone() { # phone NAME: a fresh pretend phone in its own folder
  W=$OUT/$1; mkdir -p "$W/mod"; export W
  sed -e "s#^export PATH=.*#export PATH=\"$HERE/bin:$PATH\"#" -e "s#^KEYS=.*#KEYS=\"$W/keys\"#" \
    -e 's#^      start) ;;$#&\n      sync*) echo "$line" > "$W/synced"; continue ;;#' \
    "$HERE/../module/watch.sh" > "$W/mod/watch.sh"
  echo 0 > "$W/adb_wifi_enabled"; echo 1 > "$W/development_settings_enabled"
  : > "$W/events"; : > "$W/puts"; : > "$W/fail"; allow $A
  leave
}
allow() { { echo '<keyStore version="1">'; for m in "$@"; do echo "<wifiAP bssid=\"$m\" />"; done; echo '</keyStore>'; } > "$W/keys"; }
leave() { echo 'Wifi is not connected' > "$W/status"; echo 0 > "$W/adb_wifi_enabled"; }
join() { # join MAC [NAME]
  echo 0 > "$W/adb_wifi_enabled"
  printf 'WifiInfo: SSID: "%s", BSSID: %s, MAC: 02:11:22:33:44:55, IP: /192.168.1.5, Security type: 2, Supplicant state: COMPLETED, IsPrimary: 1, Trusted: true\n' "${2:-Home}" "$1" > "$W/status"
}
settle() { # wait until the watcher has dealt with everything so far
  N=$((N+1)); echo "sync $N" >> "$W/events"; i=0
  until [ "$(cat "$W/synced" 2>/dev/null)" = "sync $N" ]; do
    i=$((i+1)); [ $i -gt 200 ] && { echo "FAIL watcher stopped responding"; return; }; sleep 0.2
  done
}
start() { $SH "$W/mod/watch.sh" > "$W/out" 2>&1 & PID=$!; settle; }
event() { printf '%s\n' "$1" >> "$W/events"; settle; }
off() { echo 0 > "$W/adb_wifi_enabled"; }
expect() { # expect 0|1 TEXT
  if [ "$(cat "$W/adb_wifi_enabled")" = "$1" ]; then echo "ok   $2"; else echo "FAIL $2"; echo "$2" >> "$W/fail"; fi
}
check() { if eval "$1"; then echo "ok   $2"; else echo "FAIL $2"; echo "$2" >> "$W/fail"; fi; }
stop() { [ -s "$W/fail" ] && cat "$W/mod/watch.log" "$W/out"; : > "$W/stop"; kill "$PID" 2>/dev/null; wait "$PID" 2>/dev/null; }

t_basic() {
  phone basic; join $A; start; expect 1 "turns on when started on a saved network"
  leave; event "$DORMANT"; event "$GONE"; join $X; event "$UP"; event "$ADDR"
  expect 0 "leaves an unsaved network alone"
  leave; event "$GONE"; join $A; event "$ADDR"; expect 1 "turns on again after rejoining"
  check '! grep -qiE "Home|([0-9a-f]{2}:){5}" "$W/mod/watch.log"' "log holds no names or addresses"
  stop
}
t_manual() {
  phone manual; join $A; start; off; event "$ADDR"; expect 0 "stays off after a manual switch-off and an address renewal"
  event '31: wlan1: <NO-CARRIER,BROADCAST> mtu 1500 state DORMANT'; event '31: wlan1: <UP> state UP'
  expect 0 "a hotspot starting does not turn it back on"
  : > "$W/ipdies"; while [ -e "$W/ipdies" ]; do sleep 0.2; done; settle; expect 0 "stays off when the network listener restarts"
  leave; event "$GONE"; join $A; event "$ADDR"; expect 1 "turns on after a real rejoin, also after a restart"
  stop
}
t_spoof() {
  phone spoof; join $X ", BSSID: $A"; start; event "$ADDR"
  check '[ ! -s "$W/puts" ]' "a network named like a saved address is not trusted"
  join $X ", BSSID: $A, MAC:"; event "$ADDR"; check '[ ! -s "$W/puts" ]' "nor with the longest name that fits (32 bytes)"
  join $A 'a", $(reboot) `id` Supplicant'; event "$ADDR"; expect 1 "odd characters in the name do no harm"
  stop
}
t_slow() {
  phone slow; join $A; : > "$W/refuse"; start; expect 0 "no address yet: cannot turn on"
  rm -f "$W/refuse"; event "$ADDR"; expect 1 "turns on once the address arrives"
  stop
}
t_roam() {
  phone roam; allow $A $B; join $A; start; join $B; : > "$W/late"
  event "$UP"; expect 1 "turns on after roaming to another saved access point"
  stop
}
t_flags() {
  phone flags; : > "$W/mod/disable"; join $A; start; expect 0 "does nothing while the module is disabled"
  rm -f "$W/mod/disable"; echo 0 > "$W/development_settings_enabled"; event "$ADDR"; expect 0 "does nothing with developer options off"
  check 'timeout 20 $SH "$W/mod/watch.sh" | grep -q "already running"' "a second watcher refuses to start"
  cp "$W/puts" "$W/before"; $SH "$W/mod/watch.sh" --check > "$W/check"
  check 'cmp -s "$W/puts" "$W/before" && grep -q "this one is saved: yes" "$W/check" && grep -q "unknown one is saved: no" "$W/check"' "--check reports and changes nothing"
  stop
}
for t in basic manual spoof slow roam flags; do ( "t_$t" ) > "$OUT/$t.txt" 2>&1 & done; wait
cat "$OUT"/*.txt
n=$(cat "$OUT"/*.txt | grep -c '^ok'); f=$(cat "$OUT"/*.txt | grep -c '^FAIL')
echo "$n passed, $f failed ($SH)"; [ "$f" = 0 ] && [ "$n" = 18 ]
