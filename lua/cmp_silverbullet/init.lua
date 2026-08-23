-- Opt-in nvim-cmp source for SilverBullet wiki links. Add "silverbullet" to
-- your cmp sources list to enable it:
--
--   require("cmp").setup({
--     sources = {
--       { name = "silverbullet" },
--       -- ... your other sources
--     },
--   })
--
-- `plugin/cmp_silverbullet.lua` registers this source automatically with
-- nvim-cmp when both plugins are loaded, so no manual `register_source`
-- call is required.

local completion = require("silverbullet.completion")
local pages = require("silverbullet.pages")
local state = require("silverbullet.state")

local source = {}

function source.new()
  return setmetatable({}, { __index = source })
end

function source:is_available()
  return require("silverbullet.config").is_configured()
end

function source:get_debug_name()
  return "silverbullet"
end

function source:get_trigger_characters()
  return { "[" }
end

function source:complete(params, callback)
  local before = params.context.cursor_before_line
  local col = #before
  local start = completion.link_start(before, col)
  if not start then
    callback({ isIncomplete = false, items = {} })
    return
  end
  local prefix = before:sub(start + 2)
  local after = params.context.cursor_after_line or ""
  local closing = after:match("^%]%]") and "" or "]]"
  local row = params.context.cursor.row - 1
  -- `start` is the 1-indexed Lua position of the opening "[[", so the
  -- 0-indexed LSP column right after "[[" (where the replacement begins)
  -- is `start + 1`.
  local edit_start_col = start + 1
  local buffer_state = state.get(params.context.bufnr)

  pages.complete(prefix, function(matches, err)
    if err then
      callback({ isIncomplete = false, items = {} })
      return
    end
    local items = {}
    for _, match in ipairs(matches) do
      local new_text = match .. closing
      table.insert(items, {
        label = new_text,
        filterText = match,
        sortText = match,
        kind = vim.lsp.protocol.CompletionItemKind.Reference,
        textEdit = {
          newText = new_text,
          range = {
            start = { line = row, character = edit_start_col },
            ["end"] = { line = row, character = col },
          },
        },
      })
    end
    callback({ isIncomplete = false, items = items })
  end, buffer_state and buffer_state.space or nil)
end

return source
