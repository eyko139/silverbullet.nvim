-- Opt-in blink.cmp source for SilverBullet wiki links. Unlike nvim-cmp,
-- blink.cmp sources are referenced by module path rather than a naming
-- convention, so no auto-registration is possible; wire it up explicitly:
--
--   require("blink.cmp").setup({
--     sources = {
--       default = { "lsp", "path", "buffer", "silverbullet" },
--       providers = {
--         silverbullet = {
--           name = "silverbullet",
--           module = "silverbullet.blink_source",
--         },
--       },
--     },
--   })

local completion = require("silverbullet.completion")
local pages = require("silverbullet.pages")
local state = require("silverbullet.state")

local M = {}

function M.new()
  return setmetatable({}, { __index = M })
end

function M:enabled()
  return require("silverbullet.config").is_configured()
end

function M:get_trigger_characters()
  return { "[" }
end

--- Best-effort extraction of the 0-indexed (row, col) cursor position from
--- a blink.cmp context. Different blink.cmp versions have used different
--- field names (`pos`, the deprecated array-style `cursor`), so fall back
--- to the window cursor when neither is present.
local function cursor_position(ctx)
  if ctx.pos then
    return ctx.pos.row, ctx.pos.col
  end
  if ctx.cursor then
    return ctx.cursor[1] - 1, ctx.cursor[2]
  end
  local cursor = vim.api.nvim_win_get_cursor(0)
  return cursor[1] - 1, cursor[2]
end

function M:get_completions(ctx, callback)
  local line = ctx.line or vim.api.nvim_get_current_line()
  local row, col = cursor_position(ctx)
  local before = line:sub(1, col)
  local start = completion.link_start(before, col)
  if not start then
    callback({ is_incomplete_forward = false, is_incomplete_backward = false, items = {} })
    return
  end
  local prefix = before:sub(start + 2)
  local after = line:sub(col + 1)
  local closing = after:match("^%]%]") and "" or "]]"
  -- `start` is the 1-indexed Lua position of the opening "[[", so the
  -- 0-indexed column right after "[[" (where the replacement begins) is
  -- `start + 1`.
  local edit_start_col = start + 1
  local buffer_state = state.get(ctx.bufnr)

  pages.complete(prefix, function(matches, err)
    if err then
      callback({ is_incomplete_forward = false, is_incomplete_backward = false, items = {} })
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
    callback({ is_incomplete_forward = false, is_incomplete_backward = false, items = items })
  end, buffer_state and buffer_state.space or nil)
end

return M
