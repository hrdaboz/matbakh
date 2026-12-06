# Security Policy

## Supported Versions

**MATBAKH | مطبخ** is currently an experimental standalone Godot 4 prototype (`0.1.0-experimental`). Security fixes are applied to the active `main` branch.

## Reporting a Vulnerability

If you discover a security or privacy issue in the repository—such as:

- Unsafe file loading, scene/script injection, or unintended network exposure,
- Exposed credentials, tokens, or secrets,
- Issues in the optional local editor/runtime MCP bridge (`addons/godot_mcp_toolkit`),

please **do not** disclose sensitive exploit details publicly before coordination. Instead, open a private Security Advisory on GitHub under the repository's **Security** tab (`https://github.com/hrdaboz/matbakh/security/advisories/new`) or contact the maintainer `@hrdaboz`.

## Runtime & Local Editor Bridge Security Notes

- The core MATBAKH game runs **offline locally** with no telemetry, external user accounts, or cloud servers.
- The optional development plugin (`addons/godot_mcp_toolkit`) binds strictly to `127.0.0.1` (`localhost`) using per-session authentication tokens written outside the repository under Godot's `user://` directory. Never expose its localhost ports (`6550–6585`) to public networks.
- Before pushing commits or building public exports, verify `.gitignore` excludes `.env`, keystores, and local build artifacts.
