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
cp README.md CREDITS.md build/Godot-LICENSE.txt build/Niva-Linux/
cp tools/linux-start.txt build/Niva-Linux/КАК-ЗАПУСТИТЬ.txt
chmod +x build/Niva-Linux/Niva.x86_64
test -s build/Niva-Linux/Niva.pck
COPYFILE_DISABLE=1 tar -czf build/Niva-Linux.tar.gz -C build \
    Niva-Linux/Niva.x86_64 Niva-Linux/Niva.pck Niva-Linux/КАК-ЗАПУСТИТЬ.txt \
    Niva-Linux/README.md Niva-Linux/CREDITS.md Niva-Linux/Godot-LICENSE.txt
gzip -t build/Niva-Linux.tar.gz
zip -j -q build/Niva-Windows.zip build/Windows/Niva.exe build/Windows/Niva.pck README.md CREDITS.md build/Godot-LICENSE.txt
unzip -tq build/Niva-Windows.zip
