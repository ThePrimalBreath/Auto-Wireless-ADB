# Runs inside the root manager's installer, which sets API and MODPATH.
[ "${API:-0}" -ge 30 ] || abort "! Needs Android 11 or newer. Wireless debugging does not exist before that."
ui_print "- On each Wi-Fi network you want to use, turn on wireless debugging once"
ui_print "  and tick \"Always allow on this network\". The module does the rest."
