#!/usr/bin/env bash
# Movie Maker uses the project's viewport for the encoded frame size.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
if test -e override.cfg; then
    echo "An override.cfg is already in use." >&2
    exit 1
fi
godot --headless --path . --import > build/crash-import.log 2>&1
printf '[display]\nwindow/size/viewport_width=1920\nwindow/size/viewport_height=1080\n' > override.cfg
trap 'mv override.cfg build/movie-settings.cfg' EXIT
if test "${1:-}" = driver; then
    tag=driver
    script=tests/driver.gd
    length=444
    check="DRIVER PASS"
    movie=build/Niva-Driver.mp4
elif test "${1:-}" = walk; then
    tag=walk
    script=tools/walk_preview.gd
    length=420
    check="WALK PASS"
    movie=build/Niva-Walk.mp4
elif test "${1:-}" = pets; then
    tag=pets
    script=tests/pets.gd
    length=829
    check="PETS PASS"
    movie=build/Niva-Pets.mp4
elif test "${1:-}" = houses; then
    tag=houses
    script=tools/houses_preview.gd
    length=765
    check="HOUSES PASS"
    movie=build/Niva-Houses.mp4
elif test "${1:-}" = garden; then
    tag=garden
    script=tools/garden_preview.gd
    length=778
    check="GARDEN PASS"
    movie=build/Niva-Garden.mp4
elif test "${1:-}" = shop; then
    tag=shop
    script=tools/shop_preview.gd
    length=585
    check="SHOP PASS"
    movie=build/Niva-Shop.mp4
else
    tag=crash
    script=tools/crash_preview.gd
    length=655
    check="PREVIEW PASS"
    movie=build/Niva-Damage.mp4
fi
log=build/$tag-movie.log
godot --path . --disable-vsync --position 30,30 --resolution 1920x1080 --write-movie "build/$tag.avi" --fixed-fps 30 --quit-after "$length" --script "$script" -- --clean --snapshots "--$tag-video" > "$log" 2>&1
grep -q "$check" "$log"
grep -q "$length frames" "$log"
if grep -q 'ERROR' "$log"; then exit 1; fi
ffmpeg -y -loglevel error -i "build/$tag.avi" -c:v libx264 -pix_fmt yuv420p -preset fast -crf 18 -movflags +faststart -c:a aac -b:a 192k "$movie"
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames -of compact "$movie"
