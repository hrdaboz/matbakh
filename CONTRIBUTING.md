# Contributing to MATBAKH | مطبخ

Thank you for your interest in contributing to **MATBAKH | مطبخ**!

**MATBAKH** is a **noncommercial, source-available** 3D culinary simulation project licensed under the [PolyForm Noncommercial License 1.0.0](LICENSE). Please review the terms below before submitting pull requests, issues, assets, or translations.

---

## Ways to Contribute

- **Bug Reports & Gameplay Testing**: Report physics edge cases, touch/mouse interaction issues, rendering bugs, or simulation inaccuracies with clear reproduction steps and Godot version details.
- **Simulation & Physics Improvements**: Enhance thermal curves, cutting/pouring mechanics, utensil ergonomics, or automated headless tests (`res://scenes/TestZurbian.tscn`, `res://scenes/TestTouch.tscn`).
- **3D Kitchen Polish & Accessibility**: Improve lighting, UI/HUD clarity, Arabic/English localization, or mobile input ergonomics.
- **Asset & Documentation Care**: Verify third-party asset licenses and improve setup instructions.

---

## Development Setup

1. Install **Godot 4.7.x** (tested on **Godot 4.7.2.stable**, `GL Compatibility` renderer).
2. Clone the repository and open the root folder (`project.godot`) in Godot.
3. Run the automated verification suite from the terminal before opening a PR:

```bash
godot --headless --import --path .
godot --headless --path . res://scenes/TestZurbian.tscn
```

Keep code modular, statically typed in GDScript where practical, and focused on single-purpose changes.

---

## Licensing, Copyright, and Contributor Terms

By participating in this project, you acknowledge and agree to the following terms:

1. **License Compatibility**: All contributions submitted to this repository must be compatible with the project's **PolyForm Noncommercial License 1.0.0** ([`LICENSE`](LICENSE)). Third-party assets or libraries introduced in a contribution must carry clear redistribution-compatible terms (such as CC0 1.0, MIT, BSD, or OFL 1.1) and be documented in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
2. **No Automatic Equity or Ownership**: Contributing code, assets, translations, bug reports, donations, or sponsorship does **not** grant equity, shares, profit-sharing, or ownership in the project or any related organization.
3. **No Implicit Copyright Assignment**: Submitting a contribution does **not** require a Contributor License Agreement (CLA) transferring ownership of your copyright to the project owner. Contributors retain their respective rights in their original contributions, subject to the applicable project license and governing law/agreements.
4. **Source Available — Not Commercial Permission**: Making source code publicly visible does not waive intellectual property rights or grant commercial rights. Any commercial use requires separate written permission or a commercial license from the rights holder.

---

## Pull Request Checklist

- [ ] Changes tested locally in Godot 4 (`TestZurbian.tscn` exits with `0` failures).
- [ ] No API keys, tokens, `.env` files, or device-specific build secrets added.
- [ ] Any new third-party asset or code reference includes verified source & license info in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- [ ] Clear summary of what changed and why.
