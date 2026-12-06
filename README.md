<div align="center">

<img src="icon.svg" alt="MATBAKH Emblem" width="84" height="84" />

# MATBAKH | مطبخ

**Learn. Experiment. Cook. Without wasting ingredients.**  
*تعلّم. جرّب. اطبخ. دون إهدار المكونات.*

[![Engine](https://img.shields.io/badge/Godot-4.7.2%20(GL%20Compatibility)-478CBF?style=flat-square&logo=godot-engine&logoColor=white)](https://godotengine.org/)
[![License](https://img.shields.io/badge/License-PolyForm%20Noncommercial%201.0.0-C8923A?style=flat-square)](LICENSE)
[![Access](https://img.shields.io/badge/Distribution-Noncommercial%20Source%20Available-241913?style=flat-square)](#license)
[![Language](https://img.shields.io/badge/UI%20%26%20Recipe-Arabic%20%2F%20English-7A4E2D?style=flat-square)](#النسخة-العربية)

A realistic interactive cooking simulation game where you can experiment, learn recipes, explore kitchen techniques, and practice cooking without wasting real ingredients.

<br />

<img src="docs/images/cover.png" alt="MATBAKH 3D Kitchen Gameplay Overview" width="100%" />

[English](#about-the-project) · [Screenshots](#screenshots) · [How to Run](#how-to-run) · [License](#license) · [النسخة العربية](#النسخة-العربية)

</div>

---

> [!IMPORTANT]
> **Source Available — Not Commercial / Not OSI Open Source**  
> **MATBAKH | مطبخ** is a **Noncommercial Source-Available Project** licensed under the [PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0) ([`LICENSE`](LICENSE)).  
> Making this source code public does **not** grant commercial usage rights and does **not** waive any intellectual property rights. It is **not** Open Source as defined by the Open Source Initiative (OSI). Commercial use requires a separate written commercial license from the rights holder.

---

## About the Project

Want to try a new recipe? Want to see what happens when you change preparation steps, heat levels, or liquid ratios? Want to practice using kitchen tools and cookware without ruining real food?

**MATBAKH | مطبخ** is an interactive 3D culinary simulation sandbox built with **Godot 4**. Instead of scripted button clicks or wasting expensive real ingredients during trial-and-error, MATBAKH places you inside an authentic Sana'ani-inspired 3D kitchen where cooking actions happen through **direct physical 3D drag-and-drop manipulation**—grabbing ingredients, washing rice, slicing vegetables with a knife on a wooden board, pouring water from a metal jug, turning gas stove knobs, stirring inside pots, placing lids, and serving finished dishes.

### Current Prototype Scope (`0.1.0-experimental`)

This repository currently ships as an **experimental vertical-slice prototype** built around one complete playable traditional recipe—**Adeni Zurbian (`الزربيان العدني`)**—designed to validate genuine 3D physical cooking interactions on mobile touchscreens and desktop.

- **Implemented now**: Single Sana'ani kitchen scene, 1 complete 5-stage playable recipe (*Adeni Zurbian*), physical 3D drag-and-drop system, real-time 3D mesh plane-slicing, thermal/moisture simulation, procedural 3D visual effects & synthesized audio, Arabic HUD, and automated headless gameplay tests.
- **Not yet implemented**: Additional recipes beyond Adeni Zurbian, multiplayer, player progression/profiles, or prebuilt downloadable store releases (these belong to the project's [Vision & Roadmap](#roadmap)).

---

## The Vision

**MATBAKH** aims to grow into an open-ended virtual culinary lab where learners, home cooks, and enthusiasts can safely experiment before stepping into a real kitchen:

- Learning authentic cooking techniques hands-on in 3D space.
- Experimenting freely with new recipes, heat adjustments, timing, and ingredient combinations.
- Observing real-time physical consequences—such as boiling, moisture evaporation, and scorching from overheating—without wasting food.
- Practicing with utensils, cookware, cutting boards, and stove controls naturally on touch and desktop devices.
- Expanding future kitchen environments, culinary traditions, and modular recipe packs.

*(The items listed in this section represent the long-term direction of MATBAKH; only the items detailed under [Gameplay Features](#gameplay-features) exist in the current codebase.)*

---

## Gameplay Features

### Implemented in the Current Prototype

- **Pure Physical 3D Drag-and-Drop (`InteractionController`)**:
  - Pick up, carry, rotate/pour, and release ingredients, cookware, utensils, spice jars, and removable pot lids directly in 3D space (`Idle → Hovering → Selecting → Grabbed → Dragging → Validating → Releasing → Completed`).
  - Automatic camera lock while holding an item so dragging never fights orbit controls, plus a subtle surface drop-shadow ring indicating valid drop placement without screen clutter.
- **Real-Time 3D Mesh Slicing (`MeshSlicer`)**:
  - Swipe the chef's knife back and forth across ingredients placed on the cutting board (`yellow-onion`, `tomato`, `lemon`, `potato`, `garlic`, `fresh-ginger`, `lamb-chunks`) to physically split 3D meshes along the cutting plane with generated cross-section interior textures (such as concentric onion rings and citrus pulp).
- **Continuous Liquid Pouring & Circular Stirring**:
  - Hovering the metal water jug (`water-jug`) or cooking oil bottle (`prep-cooking-oil`) over an open pot tilts it smoothly to pour continuous milliliters of liquid into the vessel.
  - Dragging the wooden spoon or brass ladle in circular motions inside an open pot records real stirring strokes.
- **Thermodynamic Cooking Simulation (`ThermalModel` & `GasStoveNode`)**:
  - 4 interactive stove burners with draggable/tappable control dials (heat levels `0–5`), animated flames, and pot heat conductivity/thermal mass.
  - Simulates heat transfer, boiling (`>= 100°C` / visible 3D boil bubbles at `>= 88°C`), steam puffs (`>= 82°C`), lid evaporation retention, cooking progress, and overheating/scorching warnings if cooked dry.
- **Tactile Effects & Procedural Kitchen Audio (`CookingEffects` & `SoundSynth`)**:
  - Cascading Basmati rice grains and water ripples in the copper washing basin, spice cloud bursts (`بهارات الزربيان`, `زعفران منقوع`, `كركم وهيل`), broth splashes, and procedural Web/Godot `AudioStreamGenerator` sounds (knife chops, metal clinks, piezo ignition, simmering ambience) with zero external audio files.
- **Mobile-First Camera & Minimalist Arabic HUD (`CameraRig` & `KitchenHUD`)**:
  - Smooth damped orbit, pinch-to-zoom down to `0.24 m` macro inspection distance, and instant station focus buttons (`الكل`, `التحضير`, `الموقد`, `البهارات`, `التقديم`) without gameplay shortcut buttons.

---

## Screenshots

All screenshots below are **actual unedited renders captured directly from the Godot 4 prototype** (`CaptureShots.tscn`):

| Kitchen Overview (`النظرة العامة`) | Real-Time 3D Mesh Slicing (`التقطيع الفعلي`) |
| :---: | :---: |
| ![MATBAKH 3D Kitchen Overview](docs/images/kitchen-overview.png) | ![Real-Time 3D Onion Slicing on Cutting Board](docs/images/prep-knife-slicing.png) |

| Stove Cooking & Continuous Pouring (`الطهي والسكب`) | Arabic-Labeled Spice Shelf (`رف البهارات`) |
| :---: | :---: |
| ![Stove Heating, Boiling & Water Jug Pouring](docs/images/stove-cooking-pour.png) | ![Sana'ani Spice Jars with Arabic Labels](docs/images/spices-shelf.png) |

| Washing Basin & Serving Counter — Warm Evening Mood (`الإضاءة المسائية`) |
| :---: |
| ![Copper Washing Basin and Carved Serving Platter](docs/images/serving-evening.png) |

---

## Technology Stack

| Layer | Technology | Details |
| :--- | :--- | :--- |
| **Game Engine** | [Godot Engine 4.7.2](https://godotengine.org/) | `GL Compatibility` renderer (`mobile` & desktop friendly, ETC2/ASTC textures, MSAA 3D) |
| **Scripting Language** | GDScript | Statically typed scene/simulation scripts |
| **Physics Backend** | Godot Physics 3D (`DEFAULT`) | Hybrid dynamic `RigidBody3D` gravity + static kinematic grip while carried |
| **Mesh Slicing** | `MeshSlicer` (GDScript) | Plane-triangle intersection + Andrew's Monotone Chain cross-section caps |
| **3D Assets & Lighting** | GLB 2.0 + PBR + HDRI | 17 Poly Haven CC0 GLB models, 5 PBR texture sets, 1 Radiance HDRI |
| **Audio** | Procedural `AudioStreamGenerator` | Synthesized chimes, chops, ignition, pour ticks, and boiling ambience |
| **Typography** | TrueType Arabic UI Fonts | `NotoNaskhArabicUI-Bold.ttf` & `Cairo-VariableFont.ttf` (OFL-1.1) |

---

## Getting Started

### System Requirements

- **Godot Engine**: **4.7.x** (tested on **Godot 4.7.2.stable**; requires `GL Compatibility` support).
- **OS**: Linux, Windows, macOS, or Android (API 24+).
- **GPU**: OpenGL 3.3 / OpenGL ES 3.0 capable graphics driver.

### Installation

1. Clone the repository:

```bash
git clone https://github.com/hrdaboz/matbakh.git
cd matbakh
```

2. Import assets once via Godot (either by opening the folder in the Godot Editor, or headlessly from the terminal):

```bash
godot --headless --import --path .
```

### How to Run

**Interactive Play (Desktop / X11 / Display)**:

```bash
godot --path .
```

Or open `project.godot` in the **Godot 4.7+** Editor and press **F5** (`res://scenes/MainKitchen.tscn`).

**Automated Headless Gameplay & Physics Tests**:

```bash
godot --headless --path . res://scenes/TestZurbian.tscn
```

This verifies item spawning, camera station presets, dynamic `RigidBody3D` gravity drop without countertop tunneling, touch pickup/drag locking, cutting board slicing, pouring, burner controls, spoon stirring, thermal cooking progression, and plating (`failures=0`).

**Capture Multi-Angle Visual Screenshots**:

```bash
godot --path . res://scenes/CaptureShots.tscn
```

*(Note: Android deployment uses Godot 4's standard Android Export Templates with `gl_compatibility`, `sensorLandscape`, and `minSdk 24`.)*

---

## Project Structure

```text
matbakh/
├── project.godot                 # Godot 4.7 project config, autoloads & physics layers
├── icon.svg                      # Original MATBAKH Qamariya + Haradah emblem
├── LICENSE                       # PolyForm Noncommercial License 1.0.0 (full official text)
├── THIRD_PARTY_NOTICES.md        # Complete audit of CC0 models, textures, fonts & code ports
├── CONTRIBUTING.md               # Noncommercial contribution terms & guidelines
├── CODE_OF_CONDUCT.md            # Community conduct policy
├── SECURITY.md                   # Security reporting & local MCP bridge notes
├── CHANGELOG.md                  # Release notes
├── assets/
│   ├── fonts/                    # Cairo & Noto Naskh Arabic fonts (SIL OFL-1.1)
│   ├── hdri/                     # warm-interior.hdr IBL lighting (Poly Haven CC0)
│   ├── models/                   # 17 local GLB 2.0 kitchen & produce models (CC0)
│   └── textures/                 # 5 local PBR texture sets (CC0)
├── docs/
│   └── images/                   # Cover graphic & verified gameplay screenshots
├── scenes/
│   ├── MainKitchen.tscn          # Main playable 3D Sana'ani kitchen scene
│   ├── TestZurbian.tscn          # Automated end-to-end physics & recipe verification
│   ├── TestTouch.tscn            # Touch coordinate simulation test wrapper
│   └── CaptureShots.tscn         # Multi-angle screenshot generator
├── scripts/
│   ├── audio/sound_synth.gd      # Procedural AudioStreamGenerator kitchen sound effects
│   ├── camera/camera_rig.gd      # Smooth orbit, macro pinch-zoom & station focus
│   ├── cooking/
│   │   ├── cooking_effects.gd    # Procedural 3D particle & ripple effects
│   │   ├── gas_stove.gd          # 4-burner gas range, flames & rotatable control knobs
│   │   ├── guide_beacon.gd       # Minimalist step guidance chevrons
│   │   ├── mesh_slicer.gd        # Real-time 3D plane slicer & cross-section generator
│   │   ├── recipe_db.gd          # Adeni Zurbian stages, ingredients & equipment specs
│   │   ├── thermal_model.gd      # Deterministic heat, boil, evaporation & doneness model
│   │   └── vessel_visuals.gd     # Liquid surface, boiling bubbles, solid chunks & steam
│   ├── core/
│   │   ├── glb_loader.gd         # Runtime GLB normalization & PBR material builder
│   │   ├── kitchen_builder.gd    # Kitchen geometry, spice shelf labels & item spawning
│   │   ├── main_kitchen.gd       # Root scene lifecycle, lighting mood & reset coordinator
│   │   └── sim_bus.gd            # Centralized simulation state & event bus
│   ├── interaction/
│   │   ├── drop_zone.gd          # Area3D containers (basin, board, cookware, burners, dish)
│   │   ├── interactable_item.gd  # Hybrid RigidBody3D item behavior & slicing state
│   │   └── interaction_controller.gd # Pure 3D drag-and-drop & gesture state machine
│   ├── tests/                    # Automated gameplay tests & visual shot runner
│   └── ui/kitchen_hud.gd         # Glass-pill Arabic HUD & victory summary
└── addons/godot_mcp_toolkit/     # Optional MIT-licensed Godot editor/runtime MCP bridge
```

---

## Roadmap

Planned future directions (not yet implemented):

- **Expanded Recipe Library**: Additional traditional and international recipes (e.g., *Mandi*, *Kabsa*, *Saltah*, sauces, and pastries) using data-driven recipe definitions.
- **Failure & Mistake Experimentation**: Deeper educational feedback when varying spice ratios, burning food dry, or skipping washing/prep steps.
- **Bilingual UI Toggle**: Seamless in-game switching between Arabic and English HUD labels and recipe guidance.
- **Prebuilt Desktop & Android Releases**: Official packaged binaries once core multi-recipe gameplay stabilizes.

---

## Contributing

Contributions consistent with MATBAKH's **PolyForm Noncommercial 1.0.0** license are welcome!  
Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) before opening a pull request.

Note that contributing code, assets, or donations does **not** grant equity or ownership in the project, and there is no CLA transferring copyright away from contributors.

---

## License

**MATBAKH | مطبخ** is a **Noncommercial Source-Available Project** licensed under the **PolyForm Noncommercial License 1.0.0**:

- Full license text: [`LICENSE`](LICENSE)
- Official URL: https://polyformproject.org/licenses/noncommercial/1.0.0

Key points:

- You may view, copy, modify, and share this project **solely for noncommercial purposes** (such as personal study, experimentation, research, hobby use, or qualifying noncommercial/educational institutions as defined in the license).
- **This project is NOT Open Source under the OSI definition**—it is **Source Available** for noncommercial use.
- **Commercial use is not permitted** under this license. Any commercial use requires separate written permission or a commercial license agreement from the rights holder.
- Making the source code available does **not** constitute a waiver of copyright or intellectual property rights.

---

## Acknowledgements

- **[Poly Haven](https://polyhaven.com/)** artists for the CC0 1.0 3D cookware/produce models, PBR materials, and HDRI environment (detailed per-author credits in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)).
- **[cj-dimaggio/godot-slicer](https://github.com/cj-dimaggio/godot-slicer)** (MIT) and **David Arayan's Ezy-Slice**, whose mesh-plane intersection and monotone-chain cap triangulation design inspired our GDScript `MeshSlicer` implementation.
- **Google Fonts** (`Cairo` and `Noto Naskh Arabic UI`, SIL OFL-1.1).
- **Godot Engine** contributors and **NPGameDev** (`godot-mcp-toolkit`, MIT source plugin).

---

<a name="النسخة-العربية"></a>

<div dir="rtl">

## النسخة العربية — MATBAKH | مطبخ

**تعلّم. جرّب. اطبخ. دون إهدار المكونات.**

**مطبخ (MATBAKH)** هي لعبة محاكاة تفاعلية ثلاثية الأبعاد للمطبخ تتيح لك تجربة الطبخات، وتعلّم الوصفات، واستكشاف تقنيات الطهي والتدرّب عليها بحرية، دون إهدار المكونات الحقيقية أو القلق من فشل التجارب.

### فكرة المشروع
بدلاً من إهدار الطعام أو إتلاف المكونات أثناء تجربة وصفة جديدة في المطبخ الواقعي، يمنحك **MATBAKH** بيئة مطبخ افتراضية مبنية بمحرك **Godot 4** تعتمد على **السحب والإفلات الفيزيائي المباشر بالكامل**:
- غسل الأرز في حوض الماء النحاسي مع رذاذ الماء وحبات الأرز.
- وضع الخضار واللحوم على لوح التقطيع وتقطيعها فعلياً بالسكين مع انقسام المجسمات الثلاثية الأبعاد وكشف المقطع الداخلي.
- سكب الماء والزيت عبر إمالة الإبريق والزجاجة فوق القدر، وإضافة البهارات المسماة بالعربية.
- تشغيل شعلات الموقد بتدوير المفاتيح، التحريك الدائري بالملعقة الخشبية، وضع الغطاء النحاسي ورفعه، ومراقبة الغليان والبخار والحرارة حتى التقديم.

### حالة النسخة الحالية (`0.1.0-experimental`)
- يضم المشروع حالياً **مرحلة عمودية كاملة قابلة للعب** لوصفة **الزربيان العدني (`Adeni Zurbian`)** من 5 خطوات تفاعلية.
- جميع خطط التوسّع (إضافة وصفات جديدة، دعم تبديل اللغة، وتوفير إصدارات جاهزة للتنزيل) هي **رؤية مستقبلية** قيد التطوير وليست منجزة بعد.

### الترخيص وحماية الحقوق
هذا المشروع **متاح الكود للاستخدام غير التجاري فقط (Noncommercial Source Available)** بموجب رخصة:
**PolyForm Noncommercial License 1.0.0** ([`LICENSE`](LICENSE) · https://polyformproject.org/licenses/noncommercial/1.0.0).

- **لا يُعد المشروع مفتوح المصدر (Open Source)** وفق تعريف مبادرة المصادر المفتوحة (OSI).
- **الاستخدام التجاري غير مسموح به** بموجب هذه الرخصة ويتطلب إذناً أو ترخيصاً تجارياً مستقلاً من صاحب الحقوق.
- إتاحة الكود على GitHub لا تعني التنازل عن حقوق الملكية الفكرية، كما أن المساهمة أو التبرع لا تمنح حصة أو ملكية في المشروع (راجع [`CONTRIBUTING.md`](CONTRIBUTING.md)).

</div>
