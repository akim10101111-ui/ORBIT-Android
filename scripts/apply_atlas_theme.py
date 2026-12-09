#!/usr/bin/env python3
"""Apply ATLAS visual foundation to the Mozilla Firefox for Android source tree."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1]).resolve()
colors = root / "fenix/app/src/main/res/values/colors.xml"
if not colors.exists():
    raise SystemExit(f"Firefox color resources not found: {colors}")

text = colors.read_text(encoding="utf-8")
palette = {
    "fx_mobile_layer_color_1": "#080808",
    "fx_mobile_layer_color_2": "#111111",
    "fx_mobile_layer_color_3": "#171717",
    "fx_mobile_layer_color_search": "#202020",
    "fx_mobile_layer_color_accent_opaque": "#242424",
    "fx_mobile_action_color_primary": "#F4F4F4",
    "fx_mobile_action_color_secondary": "#242424",
    "fx_mobile_text_color_primary": "#F5F5F5",
    "fx_mobile_text_color_secondary": "#A5A5A5",
    "fx_mobile_text_color_accent": "#EDEDED",
}
for name, value in palette.items():
    pattern = rf'(<color\\s+name="{re.escape(name)}"[^>]*>).*?(</color>)'
    text, count = re.subn(pattern, rf'\\g<1>{value}\\g<2>', text, count=1, flags=re.S)
    if count == 0:
        print(f"NOTICE: palette token not found: {name}")
colors.write_text(text, encoding="utf-8")

# Give the Firefox homepage and its top-level surface the near-black ATLAS canvas.
layout = root / "fenix/app/src/main/res/layout/fragment_home.xml"
if layout.exists():
    source = layout.read_text(encoding="utf-8")
    source = source.replace('android:background="?homeBackground"', 'android:background="#080808"', 1)
    layout.write_text(source, encoding="utf-8")

print("ATLAS dark palette applied to Fenix resources.")
