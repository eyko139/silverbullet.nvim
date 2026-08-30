---
name: silverbullet-test
description: Run, diagnose, and extend tests for silverbullet.nvim. Use when changing Lua behavior, HTTP transport, virtual buffers, URI handling, journaling, completion, conflict handling, or documentation that claims tested behavior.
---

# Test silverbullet.nvim

## Required checks

Run:

```sh
stylua --check lua plugin tests
scripts/test
```

If formatting fails, apply formatting before rerunning:

```sh
stylua lua plugin tests
```

## Test architecture

- `scripts/test` starts `tests/mock_server.py`.
- The script exports `SILVERBULLET_TEST_PORT`.
- Neovim runs headlessly with `tests/minimal_init.lua`.
- Assertions currently live in `tests/run.lua`.

## When adding behavior

1. Add a focused assertion near the related test section.
2. Exercise behavior through the public Lua module or Neovim autocommand where practical.
3. For HTTP behavior, extend the mock server instead of stubbing transport internals.
4. Test both successful and failure/conflict paths for writes, deletes, and remote reads.
5. Do not expose tokens in test failure output.

## Report

State:

- formatting result;
- test result;
- changed test coverage;
- any test limitation or untested platform behavior.
