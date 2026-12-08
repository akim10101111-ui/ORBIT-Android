# Tank Frontier 3D

Third-person 3D tank combat game built with Godot 4.3 for Android.

## Current playable foundation
- Full 3D arena with chase camera, directional shadows, sky, fog and industrial battlefield environment.
- Procedurally modelled tanks with independently rotating turrets, long gun barrels, track units, tread links, road wheels, hatches, optics and armor plates.
- Three enemy vehicle classes with different armor, mobility and reload characteristics.
- Wave-based combat, shell damage, destructible tanks, score, pause and redeploy flow.
- Landscape mobile HUD, touch steering, hold-to-fire and right-side drag aiming.

## Controls
- Hold the left directional pad to drive.
- Hold FIRE to shoot.
- Drag on the right half of the screen to adjust aim.
- Desktop: arrow keys / WASD to move, right mouse drag to aim, Escape to pause.

## Android build
GitHub Actions installs Godot 4.3, Android SDK platform 34 and Java 17, then exports build/TankFrontier.apk as the TankFrontier-3D-Android artifact.
Android ETC2/ASTC texture import is enabled in project.godot for Android export.
