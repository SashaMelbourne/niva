#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
target=${1:-mac}
case "$target" in
    mac) ;;
    all) mkdir -p build/Windows build/Niva-Linux
         python3 tools/linux_template.py ;;
    *) echo "Usage: bash tools/release.sh [mac|all]" >&2; exit 2 ;;
esac
touch build/.gdignore
godot --headless --path . --import
godot --headless --path . --script tests/tracks.gd
godot --headless --path . --script tests/gait.gd | tee build/gait-test.log
grep -q 'GAIT PASS' build/gait-test.log
godot --headless --path . --fixed-fps 60 --quit-after 865 --script tests/animals.gd -- --drive | tee build/animals-test.log
grep -q 'ANIMALS PASS' build/animals-test.log
godot --headless --path . --script tests/houses.gd | tee build/houses-test.log
grep -q 'HOUSES PASS' build/houses-test.log
godot --headless --path . --fixed-fps 30 --quit-after 1800 --script tests/homestead.gd -- --guest-garden | tee build/homestead-test.log
grep -q 'HOMESTEAD PASS' build/homestead-test.log
godot --headless --path . --script tests/roaming.gd | tee build/roaming-test.log
grep -q 'ROAMING PASS' build/roaming-test.log
godot --headless --path . --fixed-fps 60 --quit-after 140 --script tests/crash.gd | tee build/crash.log
grep -q 'CRASH PASS' build/crash.log
godot --headless --path . --fixed-fps 30 --quit-after 365 --script tests/driver.gd -- --clean | tee build/driver-test.log
grep -q 'DRIVER PASS' build/driver-test.log
godot --headless --path . --fixed-fps 30 --quit-after 230 --script tests/inventory.gd -- --guest-garden | tee build/inventory-test.log
grep -q 'INVENTORY PASS' build/inventory-test.log
godot --headless --path . --fixed-fps 30 --quit-after 950 --script tests/shop.gd -- --guest-garden | tee build/shop-test.log
grep -q 'SHOP PASS' build/shop-test.log
godot --headless --path . --fixed-fps 30 --quit-after 829 --script tests/pets.gd -- --clean | tee build/pets-test.log
grep -q 'PETS PASS' build/pets-test.log
godot --headless --path . --fixed-fps 60 --quit-after 520 -- --test | tee build/test.log
grep -q "TEST PASS" build/test.log
godot --headless --path . --export-release "macOS" build/Niva.app
if test "$target" = all; then
    godot --headless --path . --export-release "Windows Desktop" build/Windows/Niva.exe
    godot --headless --path . --export-release Linux build/Niva-Linux/Niva.x86_64
    godot --headless --main-pack build/Niva-Linux/Niva.pck --fixed-fps 60 --quit-after 520 -- --test | tee build/linux-pack-test.log
    grep -q 'TEST PASS' build/linux-pack-test.log
fi
codesign --verify --deep --strict build/Niva.app
bash tools/package.sh "$target"
