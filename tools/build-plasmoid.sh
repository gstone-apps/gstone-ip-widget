# gStone IP Widget
# Builds gstone-ip-widget-0.1.plasmoid as a zip of src/, with metadata.json at the zip root.
# Uses Python's zip tools because the zip program is not required.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
out="$root/gstone-ip-widget-0.1.plasmoid"
rm -f "$out"
python3 - "$root/src" "$out" <<'PY'
import os
import sys
import zipfile

src, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", compression=zipfile.ZIP_DEFLATED) as archive:
    for dirpath, dirnames, filenames in os.walk(src):
        dirnames.sort()
        for name in sorted(filenames):
            if name.endswith("~") or name.endswith(".bak"):
                continue
            full = os.path.join(dirpath, name)
            archive.write(full, os.path.relpath(full, src))
PY
