# Tank Frontier 3D

A third-person 3D armored combat game for Android, built with Godot 4.3 and the mobile-friendly GL Compatibility renderer.

## Playable systems
- Third-person chase camera and a 3D industrial battlefield with cover, roads, cargo containers, watchtowers, sky, fog and directional shadows.
- Procedurally modelled tanks with separate rotating turrets, cannon barrels, track units, tread links, road wheels, hatches, optics and armor panels.
- 7v7 team battle: one player tank, six friendly AI tanks and seven hostile AI tanks, with target selection and team elimination victory/defeat.
- Three player vehicle classes: light tank, heavy tank and tank destroyer.
- Three shell types: AP, APCR and HE. APCR has higher penetration and velocity; HE inflicts blast damage around impact.
- Directional armor model with different frontal, side and rear protection, impact angle and penetration-based damage.
- Tactical radar, battle timer, team counters, hull health, pause, spectator mode after player destruction and match results.
- Field garage, persistent credits and experience, selectable tanks and engine/armor/gun upgrades saved on the device.
- Touch steering, hold-to-fire and right-side drag aiming in landscape orientation.

## Controls
- Hold the left directional pad to drive.
- Hold FIRE to shoot.
- Select AP, APCR or HE above the fire button.
- Drag on the right half of the screen to adjust turret aim.
- Desktop: arrow keys / WASD to move, right mouse drag to aim, Escape to pause.

## Android build
GitHub Actions installs Godot 4.3, Android SDK platform 34 and Java 17, runs project import and a real OpenGL runtime smoke test under Xvfb, then exports a debug-signed ARM64 APK as the TankFrontier-3D-Android artifact.
Android ETC2/ASTC texture import is enabled in project.godot.

A persistent debug-only signing key is stored under ci/ so test APKs keep the same certificate across builds. It is not a production release key; replace it with a private release keystore before publishing.

## Scope
This is an offline single-player 7v7 bot-battle prototype/vertical slice. It does not yet include online matchmaking, player-vs-player servers, a full historical vehicle tech tree, licensed World of Tanks Blitz models, or the full content scale of World of Tanks Blitz.
