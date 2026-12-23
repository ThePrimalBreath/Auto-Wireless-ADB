#!/system/bin/sh
# Runs late in boot and in the background, so it cannot hold up startup.
MODDIR=${0%/*}
(
  until [ "$(/system/bin/getprop sys.boot_completed)" = 1 ]; do sleep 5; done
  sleep 10
  exec /system/bin/sh "$MODDIR/watch.sh"
) </dev/null >/dev/null 2>&1 &
