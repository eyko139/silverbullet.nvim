 Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `:SilverBulletSearch` now skips SilverBullet's built-in/library pages;
  the new `:SilverBulletSearchAll` command (and
  `<Plug>(SilverBulletSearchAll)`) searches every page, including built-ins.
  The excluded paths are configurable via `search.builtin_patterns`
  (default `{ "^Library/", "^_plugs/" }`).

- Local indexing for `:SilverBulletSearch` and `:SilverBulletBacklinks` now
  fetches page bodies asynchronously by default. Set
  `search.local_index.async = false` to use synchronous indexing;
  `max_concurrency` limits simultaneous page reads and `progress` controls the
  background-indexing notification.
- Journal support: `:SilverBulletJournal [offset]`,
  `:SilverBulletJournalToday`, `:SilverBulletJournalYesterday`,
  `:SilverBulletJournalTomorrow`, and the `<Plug>(SilverBulletJournal)`
  mapping open the daily journal page (`Journal/YYYY-MM-DD.md` by default).
  New journal pages are seeded from the remote `journal.template_page`
  (`Library/Std/Journal/Template` by default), falling back to the local
  `journal.template` string when the remote template cannot be fetched.
  Configurable via the new `journal` config table (`enabled`, `prefix`,
  `date_format`, `template_page`, `template`, `tag`).
- Opt-in `nvim-cmp` and `blink.cmp` completion sources for wiki links
  (`cmp_silverbullet`, `silverbullet.blink_source`), as an alternative to
  the omnifunc for users of those completion engines.

### Changed

- Completion no longer duplicates the closing `]]` when a wiki link is
  already closed.

### Fixed

- The opt-in `silverbullet.blink_source` no longer errors with
  `attempt to index field 'pos' (a nil value)` on blink.cmp versions whose
  completion context omits `ctx.pos`; it now falls back to the deprecated
  `ctx.cursor` field or the window cursor.
- Page-completion lookup errors are now reported instead of failing
  silently.

## [0.1.0] - Initial alpha release

- Open, create, edit, reload, and delete remote SilverBullet Markdown pages
  as native Neovim buffers.
- Fuzzy-find pages and search full page contents, with Telescope support
  and a dependency-free `vim.ui.select()` fallback.
- Follow `[[Page]]`, `[[Page|Alias]]`, and `[[Page#Heading]]` wiki links,
  and find backlinks to the current page.
- Detect remote changes via ETags (or a compatible fallback) and surface
  conflicts before they can be overwritten.
- Complete page names inside wiki links with the built-in omnifunc.
- Connect to multiple named SilverBullet spaces with per-space credential
  resolution.
- Diagnose configuration, authentication, proxy, and connectivity problems
  with `:checkhealth silverbullet`.

[Unreleased]: https://github.com/eyko139/silverbullet.nvim/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/eyko139/silverbullet.nvim/releases/tag/v0.1.0
