# Changelog

All notable changes to **MATBAKH | مطبخ** (Godot 4 Prototype) are documented in this file.

## [0.1.0-experimental] - 2026-12-06

### Added
- **Sana'ani 3D Kitchen Environment (`KitchenBuilder`)**: Countertops, prep island, sunlit Qamariya stained-glass window, dual lighting mood (day/warm evening), hammered brass pots/pans, earthenware Haradah, copper washing basin, and Arabic-labeled spice shelf jars (`بهارات الزربيان`, `زعفران منقوع`, `كركم وهيل`).
- **Pure 3D Physical Drag-and-Drop (`InteractionController`)**: Touch-first and desktop mouse manipulation across every kitchen object (`Idle -> Hovering -> Selecting -> Grabbed -> Dragging -> Validating -> Releasing -> Completed`) with camera-lock while dragging and dynamic `RigidBody3D` gravity drop.
- **Real-Time 3D Mesh Slicing (`MeshSlicer`)**: Pure GDScript port of `cj-dimaggio/godot-slicer` splitting ingredients cleanly along knife swipe planes with interior cross-section materials (e.g., concentric onion rings, tomato flesh, citrus rings, marbled lamb).
- **Thermal & Cooking Simulation (`ThermalModel`, `SimBus`, `VesselVisuals`, `GasStoveNode`)**: 4-burner gas range with draggable rotating knobs (levels `0–5`), vessel heat conductivity, lid steam/evaporation retention, boiling bubbles (`>= 88°C`), broth color evolution, and circular wooden-spoon stirring detection.
- **Playable Vertical Slice (`RecipeDB`)**: Complete 5-stage *Adeni Zurbian* (`الزربيان العدني`) cooking flow from washing rice and chopping onions to simmering, covering, and plating onto the serving platter.
- **Particle & Audio Feedback (`CookingEffects`, `SoundSynth`)**: Procedural rice pour & water splash ripples, spice cloud bursts, broth splash, and zero-dependency `AudioStreamGenerator` kitchen sound synthesis.
- **Automated Verification (`TestZurbian.tscn`, `CaptureShots.tscn`)**: Headless end-to-end physics/gameplay verification suite and OpenGL multi-angle screenshot generator.
- **Project Governance & Asset Documentation**: Official PolyForm Noncommercial 1.0.0 `LICENSE`, `README.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `THIRD_PARTY_NOTICES.md`, and authentic in-game screenshots under `docs/images/`.
