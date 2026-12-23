"""Builds the installable zip in dist/. The same source always gives the same file."""
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UPDATE_BINARY = """#!/sbin/sh
umask 022
OUTFD=$2
ZIPFILE=$3
mount /data 2>/dev/null
[ -f /data/adb/magisk/util_functions.sh ] || { echo "Install this from your root manager app"; exit 1; }
. /data/adb/magisk/util_functions.sh
[ "$MAGISK_VER_CODE" -ge 20400 ] || { echo "Needs Magisk 20.4 or newer"; exit 1; }
install_module
exit 0
"""

files = {p.name: p.read_text("utf-8") for p in sorted((ROOT / "module").iterdir())}
files["LICENSE"] = (ROOT / "LICENSE").read_text("utf-8")
files["META-INF/com/google/android/update-binary"] = UPDATE_BINARY
files["META-INF/com/google/android/updater-script"] = "#MAGISK\n"

version = re.search(r"^version=(\S+)$", files["module.prop"], re.M)[1]
out = ROOT / "dist" / f"auto-wireless-adb-{version}.zip"
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for name, text in files.items():
        info = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0))
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        info.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(info, text.replace("\r\n", "\n").encode())
print(out.relative_to(ROOT).as_posix(), out.stat().st_size, "bytes")
