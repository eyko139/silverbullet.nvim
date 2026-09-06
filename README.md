# silverbullet.nvim

Edit a remote [SilverBullet](https://silverbullet.md) space as a native Neovim
Markdown workspace.

Pages open in normal buffers, `:write` saves them to SilverBullet, wiki links
remain navigable, and concurrent browser edits are detected before they can be
overwritten.

## Demo

[![silverbullet.nvim demo](assets/silverbullet-demo.gif)](assets/silverbullet-demo.webm)

## Features

- Open, create, edit, reload, and delete remote Markdown pages
- Fuzzy-find pages with Telescope when available (fall back on `vim.ui.select()`)
- Follow `[[Page]]`, `[[Page|Alias]]`, and `[[Page#Heading]]` links
- Detect remote changes with ETags or a SilverBullet 2.9-compatible fallback
- Preview remote Markdown pages inside Telescope
- Search the full text of every page in a space, with built-in library pages
  excluded by default
- Find wiki-link backlinks to the current page
- Open the current page in a browser
- Complete page names inside wiki links with the built-in omnifunc, or
  opt-in nvim-cmp/blink.cmp sources
- Connect to multiple named SilverBullet spaces
- Resolve credentials only when making a request
- Diagnose configuration, authentication, proxy, and connectivity problems
  with `:checkhealth silverbullet`
- Use only core Neovim APIs and `curl`; no plugin dependencies are mandatory

## Requirements

- Neovim 0.10 or newer
- SilverBullet 2.9 or newer
- `curl` available on `PATH`

### Optional dependencies

- [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) for fuzzy
  page and content search with Markdown previews. It is selected automatically
  when installed.

## Installation

### lazy.nvim

```lua
{
  "eyko139/silverbullet.nvim",
  opts = {
    default_space = "personal",
    spaces = {
      personal = {
        url = "https://bullet.example.com",
        auth = {
          token_env = "SILVERBULLET_TOKEN",
        },
      },
    },
  },
}
```

### packer.nvim

```lua
use({
  "eyko139/silverbullet.nvim",
  config = function()
    require("silverbullet").setup({
      default_space = "personal",
      spaces = {
        personal = {
          url = "https://bullet.example.com",
          auth = {
            token_env = "SILVERBULLET_TOKEN",
          },
        },
      },
    })
  end,
})
```

### Native packages

```sh
git clone https://github.com/eyko139/silverbullet.nvim \
  ~/.local/share/nvim/site/pack/plugins/start/silverbullet.nvim
```

Then configure the plugin in `init.lua`:

```lua
require("silverbullet").setup({
  default_space = "personal",
  spaces = {
    personal = {
      url = "https://bullet.example.com",
      auth = {
        token_env = "SILVERBULLET_TOKEN",
      },
    },
  },
})
```

## Authentication

Use an environment variable whenever possible:

```lua
auth = { token_env = "SILVERBULLET_TOKEN" }
```

```sh
export SILVERBULLET_TOKEN="your-token"
```

Alternatively, `auth.token` may be a Lua callback and `auth.command` may be an
argv table that prints the token. Literal tokens in configuration are
rejected.

To enter a token securely for the current Neovim session, run
`:SilverBulletSetToken [space]` or map `<Plug>(SilverBulletSetToken)`. The
prompt uses `inputsecret()` and the token is kept only in memory.

## Configuration Options
Most of the configuration is optional, see above for the *minimal* config.
```lua
require("silverbullet").setup({
  default_space = "personal",

  spaces = {
    personal = {
      url = "https://bullet.example.com",
      auth = {
        token_env = "SILVERBULLET_TOKEN",
      },
      runtime = {
        enabled = false,
      },
      -- Optional private certificate authority:
      -- tls = {
      --   ca_file = "/path/to/private-ca.pem",
      -- },
    },

    work = {
      url = "https://work-bullet.example.com",
      auth = {
        command = { "op", "read", "op://Work/SilverBullet/token" },
      },
    },
  },

  transport = {
    executable = "curl",
    timeout_ms = 10000,
  },

  cache = {
    page_list_ttl_ms = 5000,
    page_content_ttl_ms = 30000,
  },

  search = {
    -- Page paths matching any of these Lua patterns are treated as built-in
    -- (library) content and skipped by `:SilverBulletSearch`.
    -- `:SilverBulletSearchAll` searches them as well.
    builtin_patterns = { "^Library/", "^_plugs/" },
    local_index = {
      -- Page bodies are indexed in the background for search and backlinks.
      -- Set false to retain synchronous indexing.
      async = true,
      max_concurrency = 4,
      progress = true,
    },
  },

  conflict = {
    check_on_focus = true,
    check_before_write = true,
  },

  picker = {
    -- "auto" uses Telescope when available, then falls back to vim.ui.select().
    -- Explicit alternatives: "telescope" or "builtin".
    provider = "auto",
    telescope = {
      -- Any Telescope picker options, for example:
      -- layout_strategy = "vertical",
    },
  },

  journal = {
    enabled = true,
    prefix = "Journal/",
    date_format = "%Y-%m-%d",
    -- Remote page fetched and instantiated for brand-new journal pages,
    -- mirroring SilverBullet's own Library/Std/Journal/Template.
    template_page = "Library/Std/Journal/Template",
    -- Used only when template_page cannot be fetched (missing, no
    -- permission, etc). os.date-style "\n" separated lines.
    template = "#journal\n\n",
    -- Substituted for ${config.get("journal.tag")} inside remote templates.
    tag = "journal",
  },
})
```

Credentials are resolved immediately before each request. Authentication
headers are passed to `curl` through standard input rather than command-line
arguments.

## Usage

Start with:

```vim
:checkhealth silverbullet
:SilverBulletFind
```

| Command | Description |
| --- | --- |
| `:SilverBulletSetToken [space]` | Prompt for a session-only API token |
| `:SilverBulletFind` | Select and open a page |
| `:SilverBulletFollowLink` | Follow the wiki link under the cursor |
| `:SilverBulletOpenWeb` | Open the current page in a browser |
| `:SilverBulletHome` | Open `index.md` |
| `:SilverBulletJournal [offset]` | Open the journal page `offset` days from today (default `0`) |
| `:SilverBulletJournalToday` | Open today's journal page |
| `:SilverBulletJournalYesterday` | Open yesterday's journal page |
| `:SilverBulletJournalTomorrow` | Open tomorrow's journal page |
| `:SilverBulletSearch [query]` | Search page contents, skipping built-in/library pages |
| `:SilverBulletSearchAll [query]` | Search the contents of every page, including built-ins |
| `:SilverBulletBacklinks` | Find pages linking to the current page |
| `:SilverBulletOpen {page}` | Open an existing page |
| `:SilverBulletNew {page}` | Open a new empty page |
| `:SilverBulletReload` | Reload the current page |
| `:SilverBulletReload!` | Discard local changes and reload |
| `:SilverBulletDelete` | Delete the current page after confirmation |
| `:SilverBulletHealth` | Run the SilverBullet health check |

New pages are created when their buffer is first written.

Journal pages follow SilverBullet's own convention: `Journal/YYYY-MM-DD.md`
by default. Opening a journal page that does not exist yet fetches the
remote `journal.template_page` (see [Configuration
Options](#configuration-options)) and instantiates it the way SilverBullet
would: a `tags: meta/template` page's own frontmatter is unwrapped in favor
of its nested `frontmatter: |` block, `${date.today()}`, `${date.tomorrow()}`,
`${date.yesterday()}`, and `${config.get("journal.tag")}` expressions are
evaluated, and the `|^|` cursor placeholder is consumed and used to position
the cursor. Any other `${...}` expression is left unresolved with a warning.
If the remote template cannot be fetched (missing, no permission, etc.), the
local `journal.template` string is used instead. The page itself is still
only created remotely on the first `:write`. Set `journal.enabled = false`
to disable the feature.

### Keymaps

The plugin does not define opinionated default keymaps. It provides `<Plug>`
mappings that can be assigned in your configuration:

```lua
vim.keymap.set("n", "<leader>sf", "<Plug>(SilverBulletFind)", { desc = "Find SilverBullet page" })
vim.keymap.set("n", "<leader>sk", "<Plug>(SilverBulletSetToken)", { desc = "Set SilverBullet token" })
vim.keymap.set("n", "<leader>ss", "<Plug>(SilverBulletSearch)", { desc = "Search SilverBullet pages" })
vim.keymap.set("n", "<leader>sS", "<Plug>(SilverBulletSearchAll)", { desc = "Search all SilverBullet pages" })
vim.keymap.set("n", "<leader>sb", "<Plug>(SilverBulletBacklinks)", { desc = "Show SilverBullet backlinks" })
vim.keymap.set("n", "<leader>so", "<Plug>(SilverBulletOpenWeb)", { desc = "Open SilverBullet page in browser" })
vim.keymap.set("n", "<leader>sj", "<Plug>(SilverBulletJournal)", { desc = "Open today's SilverBullet journal page" })
```

> [!WARNING]
> Do **not** map `<Plug>(SilverBulletFollowLink)` to `<CR>` (or any other key
> with pre-existing meaning, such as `<C-]>`) globally with `vim.keymap.set("n", ...)`.
> A global mapping overrides that key in *every* normal-mode buffer, including
> the quickfix/location list, netrw, help, and other plugin windows, breaking
> their native `<CR>` behavior. Always scope link-following keymaps to
> SilverBullet buffers only, as shown below.

#### Example: use `<CR>` or `gd` to follow wiki links

These buffer-local mappings only apply inside SilverBullet buffers, so they
don't replace `<CR>`'s normal behavior (e.g. in the quickfix window) or `gd`'s
usual "go to definition" meaning (e.g. via LSP) in other buffers:

```lua
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "silverbullet://*",
  callback = function(event)
    vim.keymap.set(
      "n",
      "<CR>",
      "<Plug>(SilverBulletFollowLink)",
      {
        buffer = event.buf,
        desc = "Follow SilverBullet link",
      }
    )
    vim.keymap.set(
      "n",
      "gd",
      "<Plug>(SilverBulletFollowLink)",
      {
        buffer = event.buf,
        desc = "[G]oto SilverBullet [D]efinition",
      }
    )
  end,
})
```

### Wiki-link completion
Wiki-links completion is possible with native omni-func, [blink.nvim](https://github.com/saghen/blink.nvim) or [nvim-cmp](https://github.com/hrsh7th/nvim-cmp).

#### Omnifunc
Inside an unfinished wiki link, trigger the built-in omnifunc with
`<C-x><C-o>` or map it to a preferred insert-mode key:

```lua
vim.keymap.set("i", "<C-l>", "<C-x><C-o>", {
  desc = "Complete SilverBullet page",
})
```

Selecting a page inserts the closing `]]`. Existing closing brackets are not
duplicated.

#### Opt-in nvim-cmp / blink.cmp integration

If you use [nvim-cmp](https://github.com/hrsh7th/nvim-cmp) or
[blink.cmp](https://github.com/Saghen/blink.cmp), silverbullet.nvim ships
completion sources for wiki links as an opt-in alternative to the omnifunc,
with live suggestions while typing.

For nvim-cmp, the source is registered automatically when both plugins are
loaded; just add it to your sources list:

```lua
require("cmp").setup({
  sources = {
    { name = "silverbullet" },
    -- ... your other sources
  },
})
```

For blink.cmp, reference the source module explicitly (blink.cmp has no
naming-convention auto-discovery):

```lua
require("blink.cmp").setup({
  sources = {
    default = { "lsp", "path", "buffer", "silverbullet" },
    providers = {
      silverbullet = {
        name = "silverbullet",
        module = "silverbullet.blink_source",
      },
    },
  },
})
```

## Known limitations

- The full-text and backlink index is created lazily on the first
  `:SilverBulletSearch` or `:SilverBulletBacklinks` call. Building it requires
  downloading every Markdown page once, so the first lookup can be slow.
- The index is stored only in Neovim memory and is discarded when Neovim
  exits. Later lookups in the same session download only new or changed pages.


### Full-text search

```vim
:SilverBulletSearch
:SilverBulletSearch deployment notes
:SilverBulletSearchAll deployment notes
```

`:SilverBulletSearch` skips SilverBullet's built-in content: page paths that
match any pattern in `search.builtin_patterns` (`^Library/` and `^_plugs/` by
default) are excluded from the results. `:SilverBulletSearchAll` searches every
indexed page, including those built-in and library pages. Both commands share
the same index, so the exclusion costs no extra requests.

The first search in a Neovim session builds a shared local index of page
content, searchable lines, and outgoing wiki links. Later searches compare the
cached document metadata with `GET /.fs` and download only new or changed
pages. Writes and deletes made through the plugin invalidate the affected
document immediately.

By default, page bodies are indexed in the background. Set
`search.local_index.async = false` to use synchronous indexing instead.
`max_concurrency` limits simultaneous page-body requests (default `4`), and
`progress = true` reports when background indexing begins. The initial
`GET /.fs` listing is still synchronous.

With Telescope, each indexed non-empty line becomes a fuzzy-searchable entry
and the complete page is shown in a Markdown preview at the matching line. The
optional command argument becomes Telescope's initial query.

The builtin provider prompts for a query and performs a
case-insensitive literal search before showing the results with
`vim.ui.select()`.

If an individual listing entry cannot be read, indexing skips that page,
reports the failure, and continues with the remaining pages. Search fails
entirely only when no page can be indexed.

### Backlinks

Run `:SilverBulletBacklinks` from a SilverBullet page to find other pages
containing `[[wiki links]]` to it. Selecting a result opens the source page at
the matching line.

Backlinks are computed from the filesystem API and do not require
SilverBullet's optional Runtime API. They use the same incremental document
index as full-text search, so backlink lookup is immediate after the index has
been built. Telescope displays each source page in a Markdown preview.

### Telescope previews

The page, full-text search, and backlink pickers preview remote Markdown when
Telescope is active. Disable previews or pass any other picker option through
the Telescope configuration:

```lua
picker = {
  provider = "auto",
  telescope = {
    previewer = false,
    layout_strategy = "vertical",
  },
}
```

## Reverse proxies and Authelia

Authelia or another authentication middleware may redirect terminal API
requests to an HTML login page before they reach SilverBullet.

Configure the reverse proxy with a higher-priority route for `/.fs` and,
when enabled, `/.runtime`. Keep HTTPS and SilverBullet's own token
authentication enabled on that route.

The health check reports redirects and unexpected HTML responses explicitly.

## Health checks

Run:

```vim
:checkhealth silverbullet
```

The check covers Neovim and `curl` versions, configuration, credential
providers, connectivity, authentication, filesystem access, custom CA files,
ETag support, and the optional Runtime API.

## Documenatation

- [Architecture & Internals](docs/ARCHITECTURE.md)

## Development

Run the unit, transport, and virtual-buffer tests with:

```sh
scripts/test
```

The test suite starts a local HTTP server and runs Neovim headlessly.

## License

[MIT](LICENSE)
