#!/system/bin/sh
# Turns wireless debugging on when the phone joins a Wi-Fi access point that is
# already saved for it ("Always allow on this network"). Never on other networks.
#
#   watch.sh          run the watcher (needs root)
#   watch.sh --check  print what it would do right now, change nothing

export PATH=/system/bin:/system/xbin
MODDIR=${0%/*}
LOG=$MODDIR/watch.log
PIDFILE=$MODDIR/watch.pid
KEYS=/data/misc/adb/adb_temp_keys.xml
MAC='([0-9a-f]{2}:){5}[0-9a-f]{2}'
last=

log() {
  # Records events only, never network names or addresses.
  [ "$(stat -c %s "$LOG" 2>/dev/null || echo 0)" -gt 32768 ] && : > "$LOG"
  echo "$(date '+%m-%d %H:%M:%S') $1" >> "$LOG"
}

current_ap() {
  # The network name comes first on this line and a stranger chooses it. A name
  # holds 32 bytes at most, too short to fake the 33 of ", BSSID: <mac>, MAC: ".
  # "IsPrimary: 0" is a second connection that Android does not use for adb.
  cmd wifi status </dev/null 2>/dev/null | grep -a 'Supplicant state: COMPLETED' |
    grep -av ', IsPrimary: 0' | grep -aioE ", BSSID: $MAC, MAC: " | head -n 1 |
    grep -ioE "$MAC" | tr 'A-F' 'a-f'
}

saved_aps() {
  # Android 12 and up store this file as binary XML, Android 11 as plain text.
  { abx2xml "$KEYS" - || cat "$KEYS"; } </dev/null 2>/dev/null |
    grep -aioE "bssid=\"$MAC\"" | grep -ioE "$MAC" | tr 'A-F' 'a-f' | sort -u
}

is_saved() { saved_aps | grep -qxF "$1"; }
is_on() { [ "$(settings get global adb_wifi_enabled </dev/null)" = 1 ]; }
dev_options_on() { [ "$(settings get global development_settings_enabled </dev/null)" = 1 ]; }

turn_on() {
  # Android switches it off itself when the network changes, so let that settle
  # first, then confirm that it stays on.
  sleep 5
  for try in 1 2 3; do
    [ "$(current_ap)" = "$1" ] || { last=; log "network changed again"; return; }
    if is_on; then
      sleep 3
      is_on && { log "wireless debugging is on"; return; }
    fi
    settings put global adb_wifi_enabled 1 </dev/null
    sleep 3
  done
  if is_on; then
    log "wireless debugging is on"
  else
    last=  # so the next network event, such as a late IP address, tries again
    log "could not turn it on yet"
  fi
}

handle() {
  if [ -e "$MODDIR/disable" ] || [ -e "$MODDIR/remove" ]; then return; fi
  ap=$(current_ap)
  if [ -z "$ap" ]; then
    # After roaming, Android can name the new access point a moment late.
    case $1 in *'state UP'*) sleep 2; ap=$(current_ap) ;; esac
  fi
  [ -n "$ap" ] || { last=; return; }
  # Act once per connection, so switching it off by hand is respected.
  [ "$ap" = "$last" ] && return
  last=$ap
  dev_options_on || { log "developer options are off, leaving alone"; return; }
  is_saved "$ap" || { log "network not saved, leaving alone"; return; }
  turn_on "$ap"
}

if [ "$1" = --check ]; then
  ap=$(current_ap)
  echo "connected: $([ -n "$ap" ] && echo yes || echo no)"
  echo "saved access points: $(saved_aps | grep -c .)"
  echo "this one is saved: $([ -n "$ap" ] && is_saved "$ap" && echo yes || echo no)"
  echo "unknown one is saved: $(is_saved 02:00:00:00:00:01 && echo yes || echo no)"
  echo "developer options: $(dev_options_on && echo on || echo off)"
  echo "wireless debugging: $(is_on && echo on || echo off)"
  exit 0
fi

# Only one watcher at a time. A second one would undo a manual switch-off.
old=$(cat "$PIDFILE" 2>/dev/null)
if [ -n "$old" ] && [ "$old" != $$ ] && grep -aq 'watch\.sh' "/proc/$old/cmdline" 2>/dev/null; then
  echo "already running"
  exit 0
fi
echo $$ > "$PIDFILE"

wifi=$(getprop wifi.interface)
wifi=${wifi:-wlan0}
first=start
log "watcher started"
while :; do
  # The kernel announces network changes, so this sleeps until one happens.
  { echo $first; ip -o monitor link address 2>/dev/null </dev/null; } | while read -r line; do
    case $line in
      start) ;;
      # Same connection as before the listener stopped, so nothing to turn on.
      resume) last=$(current_ap); continue ;;
      *": wlan"* | *": $wifi"*) ;;
      *) continue ;;
    esac
    # Only the main Wi-Fi link going down ends a connection, not a hotspot.
    case $line in
      *": $wifi"[0-9]*) ;;
      *": $wifi"*)
        case $line in
          *Deleted*' inet '* | *'state DOWN'* | *'state DORMANT'* | *NO-CARRIER*) last= ;;
        esac ;;
    esac
    handle "$line"
  done
  log "network listener stopped, restarting"
  first=resume
  sleep 30
done
