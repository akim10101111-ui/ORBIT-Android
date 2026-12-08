#!/usr/bin/env bash
set -euo pipefail
BASE="https://raw.githubusercontent.com/eturner58/game-assets/main"
NATURE="assets/world/nature"
FACTORY="assets/world/factory"
mkdir -p "$NATURE" "$FACTORY"
fetch() {
  local source="$1"
  local target="$2"
  curl --fail --location --silent --show-error --retry 3 "$BASE/$source" -o "$target"
  test -s "$target"
}
fetch "kenney/3D%20assets/Nature%20Kit/License.txt" "$NATURE/LICENSE-Kenney-Nature.txt"
fetch "kenney/3D%20assets/Factory%20Kit/License.txt" "$FACTORY/LICENSE-Kenney-Factory.txt"
mkdir -p "$FACTORY/Textures"
fetch "kenney/3D%20assets/Factory%20Kit/Models/GLB%20format/Textures/colormap.png" "$FACTORY/Textures/colormap.png"
for asset in tree_pineTallA_detailed tree_pineTallB_detailed tree_oak tree_detailed rock_largeA rock_largeB rock_tallA plant_bushDetailed fence_planks fence_simple stump_old; do
  fetch "kenney/3D%20assets/Nature%20Kit/Models/GLTF%20format/$asset.glb" "$NATURE/$asset.glb"
done
for asset in crane machine-fortified pipe-large-long pipe-large-bend conveyor-bars box-large; do
  fetch "kenney/3D%20assets/Factory%20Kit/Models/GLB%20format/$asset.glb" "$FACTORY/$asset.glb"
done
echo "Kenney CC0 environment assets fetched:"
du -sh "$NATURE" "$FACTORY"
