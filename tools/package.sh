#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --path . --script tools/notices.gd
test -s build/Godot-LICENSE.txt
ditto -c -k --sequesterRsrc --keepParent build/Niva.app build/Niva-macOS.zip
zip -j -q build/Niva-macOS.zip README.md CREDITS.md build/Godot-LICENSE.txt
unzip -tq build/Niva-macOS.zip
if test "${1:-mac}" != all; then exit 0; fi
cp README.md CREDITS.md build/Godot-LICENSE.txt build/Windows/
python3 tools/package_linux.py
gzip -t build/Niva-Linux.tar.gz
zip -j -q build/Niva-Windows.zip build/Windows/Niva.exe build/Windows/Niva.pck README.md CREDITS.md build/Godot-LICENSE.txt
unzip -tq build/Niva-Windows.zip
