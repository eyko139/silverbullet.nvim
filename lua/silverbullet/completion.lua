local pages = require("silverbullet.pages")
local state = require("silverbullet.state")

local M = {}

--- Find the start column (0-indexed, exclusive of the opening `[[`) of an
--- unclosed wiki link before `col` on `line`, or nil if the cursor is not
--- inside one. Shared by the omnifunc and the opt-in cmp/blink.cmp sources.
function M.link_start(line, col)
  local before = line:sub(1, col)
  return before:match(".*()%[%[[^%]]*$")
end

function M.omnifunc(findstart, base)
  if findstart == 1 then
    local line = vim.api.nvim_get_current_line()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local start = M.link_start(line, col)
    if not start then
      return -2
    end
    return start + 1
  end
  local buffer_state = state.get(vim.api.nvim_get_current_buf())
  local result = {}
  local completion_err
  pages.complete(base, function(matches, err)
    local cursor_col = vim.api.nvim_win_get_cursor(0)[2]
    local after_cursor = vim.api.nvim_get_current_line():sub(cursor_col + 1)
    local closing = after_cursor:match("^%]%]") and "" or "]]"
    result = vim.tbl_map(function(match)
      return {
        word = match .. closing,
        abbr = match,
      }
    end, matches)
    completion_err = err
  end, buffer_state and buffer_state.space or nil)
  if completion_err then
    vim.schedule(function()
      require("silverbullet.log").error("page completion failed: " .. completion_err)
    end)
  end
  return result
end

return M
