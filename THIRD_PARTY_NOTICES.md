# Third-Party Assets, Code Ports, Fonts & Notices

This file documents all external assets, fonts, plugins, and ported algorithms present in **MATBAKH | مطبخ**, alongside their original authors, licenses, and sources. All original project code, scene design, simulation logic, shaders/effects, synthesized audio, and brand artwork (`icon.svg`) remain proprietary to the rights holder and are released under the **PolyForm Noncommercial License 1.0.0** ([`LICENSE`](LICENSE)).

---

## 1. 3D Models (17 GLB 2.0 Files — CC0 1.0 Universal)

All GLB 2.0 models in `assets/models/` were sourced from [Poly Haven](https://polyhaven.com/) under **CC0 1.0 Universal (Public Domain Dedication)**.

| Asset | Local Path | Author | License | Source |
| :--- | :--- | :--- | :--- | :--- |
| Brass Pot 01 | `assets/models/brass-pot-large.glb` | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/brass_pot_01 |
| Brass Pot 02 | `assets/models/brass-pot-medium.glb` | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/brass_pot_02 |
| Brass Pan 01 | `assets/models/brass-pan.glb` | Rico Cilliers | CC0 1.0 | https://polyhaven.com/a/brass_pan_01 |
| Pot Enamel 01 | `assets/models/enamel-pot.glb` | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/pot_enamel_01 |
| Ceramic Pot | `assets/models/clay-haradah.glb` | Aron Łyczek | CC0 1.0 | https://polyhaven.com/a/ceramic_pot |
| Wooden Cutting Board | `assets/models/cutting-board.glb` | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/wooden_cutting_board |
| Wooden Bowl 01 | `assets/models/mixing-bowl.glb` | Oliver Harries | CC0 1.0 | https://polyhaven.com/a/wooden_bowl_01 |
| Carved Wooden Plate | `assets/models/serving-dish.glb` | Jan Martens | CC0 1.0 | https://polyhaven.com/a/carved_wooden_plate |
| Wooden Spoon | `assets/models/wooden-spoon.glb` | Ronnie Barter | CC0 1.0 | https://polyhaven.com/a/wooden_spoon |
| Metal Jug | `assets/models/water-jug.glb` | Anzor Lezhava | CC0 1.0 | https://polyhaven.com/a/metal_jug |
| Brass Diya Lantern | `assets/models/brass-lantern.glb` | Bhargav Kubal | CC0 1.0 | https://polyhaven.com/a/brass_diya_lantern |
| Tea Set 01 | `assets/models/adani-tea-set.glb` | James Ray Cock, Rico Cilliers, Jurita Burger | CC0 1.0 | https://polyhaven.com/a/tea_set_01 |
| Wicker Basket 01 | `assets/models/wicker-basket.glb` | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/wicker_basket_01 |
| Yellow Onion | `assets/models/ingredient-onion.glb` | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/yellow_onion |
| Lemon | `assets/models/ingredient-lemon.glb` | Kuutti Siitonen | CC0 1.0 | https://polyhaven.com/a/lemon |
| Food Pomegranate 01 | `assets/models/ingredient-pomegranate.glb` | Oliver Harries | CC0 1.0 | https://polyhaven.com/a/food_pomegranate_01 |
| Food Ginger 01 | `assets/models/ingredient-ginger.glb` | Oliver Harries | CC0 1.0 | https://polyhaven.com/a/food_ginger_01 |

---

## 2. PBR Textures & HDRI Environment (CC0 1.0 Universal)

| Asset | Local Path | Author | License | Source |
| :--- | :--- | :--- | :--- | :--- |
| Clay Plaster | `assets/textures/wall-plaster/` | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/clay_plaster |
| American Walnut Veneer | `assets/textures/cabinet-walnut/` | Jenelle van Heerden | CC0 1.0 | https://polyhaven.com/a/american_walnut_veneer |
| Patterned Terracotta Tiling | `assets/textures/floor-terracotta/` | Amal Kumar | CC0 1.0 | https://polyhaven.com/a/patterned_terracotta_tiling |
| Granite Tile 02 | `assets/textures/counter-basalt/` | Charlotte Baglioni | CC0 1.0 | https://polyhaven.com/a/granite_tile_02 |
| Marble 01 | `assets/textures/backsplash-stone/` | Rob Tuytel | CC0 1.0 | https://polyhaven.com/a/marble_01 |
| Lythwood Lounge HDRI | `assets/hdri/warm-interior.hdr` | Greg Zaal | CC0 1.0 | https://polyhaven.com/a/lythwood_lounge |

---

## 3. Typography (`assets/fonts/`)

| Font | File | License | Source |
| :--- | :--- | :--- | :--- |
| Cairo | `assets/fonts/Cairo-VariableFont.ttf` | SIL Open Font License 1.1 (OFL-1.1) | Google Fonts (`Cairo`, Mohamed Gaber) |
| Noto Naskh Arabic UI Bold | `assets/fonts/NotoNaskhArabicUI-Bold.ttf` | SIL Open Font License 1.1 (OFL-1.1) | Google Noto Fonts (`Noto Naskh Arabic`) |

---

## 4. Third-Party Code & Editor Plugins

### A. `MeshSlicer` (`scripts/cooking/mesh_slicer.gd`) — MIT License Port
- **Ported From**: [cj-dimaggio/godot-slicer](https://github.com/cj-dimaggio/godot-slicer) (originally inspired by David Arayan's Ezy-Slice)
- **Original Copyright**: `Copyright (c) 2020 CJ DiMaggio`
- **Original License**: MIT License (full notice preserved below):
  > Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND...

### B. `addons/godot_mcp_toolkit` (Optional Development Plugin) — MIT License (Source Only)
- **Author**: NPGameDev (`godot-mcp-toolkit` v1.1.2)
- **Source Code License**: MIT License (`Copyright (c) 2026 NPGameDev`), included in [`addons/godot_mcp_toolkit/LICENSE`](addons/godot_mcp_toolkit/LICENSE) and [`addons/godot_mcp_toolkit/ATTRIBUTIONS.md`](addons/godot_mcp_toolkit/ATTRIBUTIONS.md).
- **Important Brand Exclusion**: Per the author's notice, the MIT license covers source code **only** and does not cover the plugin's logo/brand artwork (`addons/godot_mcp_toolkit/icon.svg`), which is excluded from public redistribution via `.gitignore`.
- **Root Project Icon (`icon.svg`)**: Original MATBAKH vector emblem (*Sana'ani Qamariya arch + Haradah pot*), authored originally for this project.

---

## 5. Audio

- All kitchen audio (`scripts/audio/sound_synth.gd`) is synthesized procedurally in code via Godot's `AudioStreamGenerator`. Zero third-party audio samples or external music tracks are bundled.
