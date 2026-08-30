# silverbullet.nvim contributor guide

## Project

- Lua plugin for Neovim 0.10+ that edits remote SilverBullet spaces.
- Runtime code is in `lua/silverbullet/`.
- Plugin entry points are in `plugin/`.
- Tests use headless Neovim plus `tests/mock_server.py`.

## Commands

- Run all tests: `scripts/test`
- Check formatting: `stylua --check lua plugin tests`
- Apply formatting: `stylua lua plugin tests`

## Change rules

- Keep `plugin/silverbullet.lua` startup-safe: do not make network requests while it loads.
- Keep HTTP/curl behavior in `lua/silverbullet/transport/curl.lua`.
- Keep SilverBullet HTTP status interpretation in `lua/silverbullet/client/fs.lua`.
- Route remote-path handling through `lua/silverbullet/uri.lua`.
- Preserve guarded-write and conflict semantics; never silently overwrite remote edits.
- Do not log credentials, Authorization headers, or bearer tokens.
- Add or update tests in `tests/` for behavior changes.
- Update `README.md`, `CHANGELOG.md`, and `docs/ARCHITECTURE.md` when public behavior or architecture changes.

## Before reporting completion

1. Run StyLua on changed Lua files.
2. Run `scripts/test`.
3. State which checks passed and any checks not run.
