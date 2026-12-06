# MATBAKH 3D Character Asset Slot (`public/assets/characters/`)

This directory is reserved for the Phase 2 commissioned Blender-authored 3D rigged character asset:

- Target filename: `chef-salem.glb`
- Target rig & animation clips: `Idle`, `Greeting`, `Talking`, `Explaining`, `Celebrating`, `Reacting`
- Activation flag: `src/character/chefConfig.ts` -> `CHEF_3D_ASSET_CONFIG.glbAvailable = true`

In Phase 1, `ChefCharacter3D.tsx` cleanly keeps the runtime GLB slot inactive (preventing unnecessary network 404 errors) while the bespoke animated 2.5D illustrated Yemeni chef mentor (`src/components/chef/ChefIllustration25D.tsx`) presents Chef Salem (الشيف سالم) with all six animation states.

See `docs/CHEF_CHARACTER_SPEC.md` for complete art direction, skeletal rigging rules, polygon/texture budgets, and third-party marketplace license audit results.
