#!/usr/bin/env bash
set -euo pipefail
BASE="https://raw.githubusercontent.com/zuujis-cc0/polyhaven-textures-ground-and-terrain-4/main"
ROOT="assets/terrain_pbr"
ARCHIVE="assets/terrain_pbr_library.zip"
MANIFEST="$(mktemp)"
mkdir -p "$ROOT" assets
curl --fail --location --silent --show-error --retry 3 "$BASE/MANIFEST.tsv" -o "$MANIFEST"
materials=(mud_forest muddy_tracks park_dirt park_sand pebble_ground_01 pebbles raked_dirt red_dirt_mud_01 red_laterite_soil_stones red_mud_stones red_sand river_small_rocks rock_ground rock_ground_02 rock_path rocks_ground_01 rocky_gravel rocky_trail)
maps=(ao arm diff disp nor_dx nor_gl rough)
for material in "${materials[@]}"; do
  mkdir -p "$ROOT/$material/2k"
  for map in "${maps[@]}"; do
    relative="$material/2k/${material}_${map}_2k.jpg"
    target="$ROOT/$relative"
    curl --fail --location --silent --show-error --retry 3 "$BASE/$relative" -o "$target"
    expected="$(awk -F '\t' -v path="$relative" '$1 == path { print $3; exit }' "$MANIFEST")"
    if [[ -z "$expected" ]]; then
      echo "Missing SHA-256 manifest entry: $relative" >&2
      exit 1
    fi
    echo "$expected  $target" | sha256sum --check --status
  done
done
rm -f "$ARCHIVE"
zip -q -r -0 "$ARCHIVE" "$ROOT"
rm -rf "$ROOT"
rm -f "$MANIFEST"
test -s "$ARCHIVE"
echo "Verified 18 Poly Haven CC0 2K PBR ground sets:"
du -h "$ARCHIVE"
