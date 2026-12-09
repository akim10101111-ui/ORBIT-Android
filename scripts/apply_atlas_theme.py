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
    pattern = rf'(<color\s+name="{re.escape(name)}"[^>]*>).*?(</color>)'
    text, count = re.subn(pattern, rf'\g<1>{value}\g<2>', text, count=1, flags=re.S)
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

# Replace the default start-page content with an ATLAS discovery landing surface.
home_fragment = root / "fenix/app/src/main/java/org/mozilla/fenix/home/HomeFragment.kt"
if home_fragment.exists():
    source = home_fragment.read_text(encoding="utf-8")
    imports = [
        "import androidx.compose.ui.platform.ComposeView",
        "import androidx.compose.ui.platform.setContent",
    ]
    for item in imports:
        if item not in source:
            source = source.replace("import androidx.compose.ui.platform.ViewCompositionStrategy", "import androidx.compose.ui.platform.ViewCompositionStrategy\n" + item, 1)
    anchor_start = source.find("        super.onViewCreated(view, savedInstanceState)")
    block = """        // ATLAS custom discovery homepage. Existing GeckoView browsing, tabs and menus remain intact.
        binding.homeAppBar.isVisible = false
        binding.sessionControlRecyclerView.isVisible = false
        binding.toolbarLayout.isVisible = false
        val atlasHome = ComposeView(requireContext()).apply {
            setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnViewTreeLifecycleDestroyed)
            setContent {
                AtlasHomeScreen(
                    onSearch = { sessionControlInteractor.onNavigateSearch() },
                    onTabs = { binding.tabButton.performClick() },
                    onMenu = { binding.menuButton.performClick() },
                )
            }
        }
        binding.root.addView(
            atlasHome,
            CoordinatorLayout.LayoutParams(
                CoordinatorLayout.LayoutParams.MATCH_PARENT,
                CoordinatorLayout.LayoutParams.MATCH_PARENT,
            ),
        )
"""
    if "Atlas custom discovery homepage" not in source:
        if anchor_start < 0:
            raise SystemExit("Could not locate HomeFragment onViewCreated insertion point")
        anchor_end = source.find("\\n", anchor_start) + 1
        source = source[:anchor_end] + block + source[anchor_end:]
    home_fragment.write_text(source, encoding="utf-8")

atlas_screen = root / "fenix/app/src/main/java/org/mozilla/fenix/home/AtlasHomeScreen.kt"
atlas_screen.write_text(r'''package org.mozilla.fenix.home

import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.Button
import androidx.compose.material.ButtonDefaults
import androidx.compose.material.MaterialTheme
import androidx.compose.material.Surface
import androidx.compose.material.Text
import androidx.compose.material.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun AtlasHomeScreen(onSearch: () -> Unit, onTabs: () -> Unit, onMenu: () -> Unit) {
    var dark by remember { mutableStateOf(true) }
    var section by remember { mutableStateOf("Discover") }
    val background = if (dark) Color(0xFF080808) else Color(0xFFF4F2EF)
    val foreground = if (dark) Color(0xFFF4F2F0) else Color(0xFF171717)
    val muted = if (dark) Color(0xFF92908E) else Color(0xFF77736F)
    val drift by rememberInfiniteTransition(label = "atlas-drift").animateFloat(
        initialValue = -7f,
        targetValue = 7f,
        animationSpec = infiniteRepeatable(tween(4200), RepeatMode.Reverse),
        label = "floating-cards",
    )

    Box(Modifier.fillMaxSize().background(background)) {
        Box(
            Modifier.align(Alignment.Center).size(250.dp)
                .background(
                    Brush.radialGradient(listOf(Color(0x332D5260), Color.Transparent)),
                    RoundedCornerShape(180.dp),
                ).blur(28.dp),
        )
        FloatingArtwork(Modifier.align(Alignment.TopStart).offset(26.dp, 125.dp + drift.dp).rotate(-13f), "FORM", Color(0xFFB36B43), Color(0xFF302C45), onSearch)
        FloatingArtwork(Modifier.align(Alignment.TopEnd).offset((-22).dp, 175.dp - drift.dp).rotate(12f), "OBJECT", Color(0xFF76504B), Color(0xFF283A42), onSearch)
        FloatingArtwork(Modifier.align(Alignment.BottomStart).offset(20.dp, (-118).dp - drift.dp).rotate(9f), "STUDIO", Color(0xFF455B69), Color(0xFFB58B62), onSearch)
        FloatingArtwork(Modifier.align(Alignment.BottomEnd).offset((-18).dp, (-145).dp + drift.dp).rotate(-11f), "VISUAL", Color(0xFFB17A52), Color(0xFF493C50), onSearch)

        Column(Modifier.fillMaxSize().padding(horizontal = 22.dp, vertical = 18.dp)) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                listOf("Discover", "Collections", "Explore").forEach { item ->
                    TextButton(onClick = { section = item }) {
                        Text(item, color = if (section == item) foreground else muted, fontSize = 12.sp)
                    }
                }
                Spacer(Modifier.weight(1f))
                TextButton(onClick = onTabs) { Text("Tabs", color = foreground, fontSize = 12.sp) }
                TextButton(onClick = onMenu) { Text("•••", color = foreground, fontSize = 14.sp) }
            }
            Spacer(Modifier.weight(1f))
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("ATLAS", color = foreground, fontSize = 54.sp, fontWeight = FontWeight.Light, letterSpacing = (-2).sp)
                Text("A discovery engine for the curious", color = muted, fontSize = 12.sp)
                Spacer(Modifier.height(24.dp))
                Surface(
                    modifier = Modifier.fillMaxWidth(),
                    color = if (dark) Color(0xFF171717) else Color.White,
                    shape = RoundedCornerShape(18.dp),
                    elevation = 8.dp,
                ) {
                    Row(Modifier.padding(7.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text("⌕", Modifier.padding(horizontal = 12.dp), color = muted, fontSize = 24.sp)
                        Text("Search the web", Modifier.weight(1f).clickable(onClick = onSearch), color = muted, fontSize = 14.sp)
                        Button(
                            onClick = onSearch,
                            shape = RoundedCornerShape(13.dp),
                            colors = ButtonDefaults.buttonColors(backgroundColor = if (dark) Color(0xFFF2F0ED) else Color(0xFF171717)),
                        ) {
                            Text("Search", color = if (dark) Color(0xFF111111) else Color.White)
                        }
                    }
                }
                Spacer(Modifier.height(15.dp))
                Text("Web     Images     News     Places", color = muted, fontSize = 11.sp)
            }
            Spacer(Modifier.weight(1f))
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                TextButton(onClick = { dark = !dark }) { Text(if (dark) "●  Dark   ○  Light" else "○  Dark   ●  Light", color = muted, fontSize = 11.sp) }
                Spacer(Modifier.weight(1f))
                Text("Scroll to explore  ↓", Modifier.clickable(onClick = onSearch), color = muted, fontSize = 11.sp)
            }
        }
    }
}

@Composable
private fun FloatingArtwork(modifier: Modifier, label: String, first: Color, second: Color, onClick: () -> Unit) {
    Box(
        modifier.size(width = 92.dp, height = 116.dp)
            .rotate(0f)
            .background(Brush.linearGradient(listOf(first, second)), RoundedCornerShape(9.dp))
            .clickable(onClick = onClick)
            .padding(9.dp),
    ) {
        Text(label, Modifier.align(Alignment.BottomStart), color = Color.White.copy(alpha = 0.78f), fontSize = 8.sp, letterSpacing = 1.2.sp)
        Box(Modifier.align(Alignment.Center).size(35.dp).background(Color.White.copy(alpha = 0.14f), RoundedCornerShape(50)))
    }
}
''', encoding="utf-8")

print("ATLAS landing screen and homepage wiring applied.")

