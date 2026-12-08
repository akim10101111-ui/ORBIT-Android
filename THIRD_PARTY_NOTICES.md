# Third-party assets

## 3D tank models from PanzerWar

- Source repository: https://github.com/11one/PanzerWar
- Upstream author attribution: Doreamonsky (2017).
- Upstream repository license: MIT; full license text is included in `LICENSES/PanzerWar-MIT.txt`.

Imported assets:
- `assets/vehicles/is_2.fbx` — `Assets/Res/Vehicles/Ground/res/Tank_Packages/Russia/HT/IS-2/IS.FBX`
- `assets/vehicles/kv2.fbx` — `Assets/Res/Vehicles/Ground/res/Tank_Packages/Russia/HT/KV2/KV2.FBX`
- `assets/vehicles/t34_85.fbx` — `Assets/Res/Vehicles/Ground/res/Tank_Packages/Russia/MT/T-34-85/T-34-85.FBX`

The models are included from the MIT-licensed PanzerWar repository. Keep this notice and the upstream MIT license when redistributing these assets. Some original FBX material references point to external DDS texture files that are not present in the upstream repository tree; the current Godot implementation reapplies in-game materials to the meshes.


## Kenney environment assets

- Kenney Nature Kit 2.1 — CC0 1.0; used for trees, rocks, shrubs, fences and stumps. Source: https://kenney.nl/assets/nature-kit
- Kenney Factory Kit 3.0 — CC0 1.0; used for industrial cranes, machinery, pipes and conveyor props. Source: https://kenney.nl/assets/factory-kit
- License files are downloaded into `assets/world/nature/` and `assets/world/factory/` by `scripts/fetch_game_assets.sh` during CI builds.
