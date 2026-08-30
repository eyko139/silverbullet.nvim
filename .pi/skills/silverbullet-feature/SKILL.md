---
name: silverbullet-feature
description: Implement or modify silverbullet.nvim features safely. Use for changes involving remote pages, buffers, SilverBullet HTTP APIs, curl transport, credentials, paths, links, search, journaling, or conflict handling.
---

# Implement a silverbullet.nvim change

## First inspect

Read the relevant module and its tests. For cross-layer work, read:

- `docs/ARCHITECTURE.md`
- `lua/silverbullet/uri.lua`
- `lua/silverbullet/client/fs.lua`
- `lua/silverbullet/transport/curl.lua`
- `lua/silverbullet/buffer.lua`

## Boundaries

- Keep transport-specific curl details in `transport/curl.lua`.
- Keep SilverBullet HTTP status interpretation in `client/fs.lua`.
- Keep URI normalization and encoding in `uri.lua`.
- Keep Neovim buffer lifecycle behavior in `buffer.lua`.
- Keep public command registration in `commands.lua`.
- Do not add startup networking to `plugin/silverbullet.lua`.

## Safety requirements

- Never put bearer tokens in command argv, notifications, errors, or logs.
- Use URI normalization for remote paths; do not reimplement path escaping.
- Preserve optimistic concurrency behavior for writes.
- Prefer server-side preconditions such as ETags when supported.
- Treat failed remote writes as failures: preserve modified local buffer content.
- Update tests and architecture/readme documentation when externally observable behavior changes.

## Validation

Follow the `silverbullet-test` skill's required checks before completion.
