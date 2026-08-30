local buffer = require("silverbullet.buffer")
local config = require("silverbullet.config")
local fs = require("silverbullet.client.fs")
local log = require("silverbullet.log")
local state = require("silverbullet.state")
local uri = require("silverbullet.uri")

local M = {}

local function date_at(offset_days, date_format)
  local t = os.date("*t")
  t.day = t.day + (offset_days or 0)
  return os.date(date_format, os.time(t))
end

--- Build the journal page name for `offset_days` days from today.
--- Uses os.date/os.time round-tripping so month/year/DST boundaries are
--- normalized correctly instead of naively adding offset_days * 86400.
function M.page_name(offset_days)
  local journal = config.get().journal
  return journal.prefix .. date_at(offset_days, journal.date_format)
end

--- Extract the nested `frontmatter: |` block scalar from a SilverBullet
--- `tags: meta/template` page's own frontmatter. That block describes the
--- frontmatter to give the *destination* page; it must not be confused
--- with the template page's own frontmatter.
local function nested_frontmatter(meta_frontmatter)
  local collected = {}
  local collecting = false
  for _, line in ipairs(vim.split(meta_frontmatter, "\n", { plain = true })) do
    if collecting then
      if line == "" or line:match("^%s") then
        table.insert(collected, (line:gsub("^  ", "")))
      else
        collecting = false
      end
    end
    if not collecting and line:match("^frontmatter:%s*|%s*$") then
      collecting = true
    end
  end
  while collected[#collected] == "" do
    table.remove(collected)
  end
  if #collected == 0 then
    return nil
  end
  return table.concat(collected, "\n")
end

--- Unwrap a `tags: meta/template` page into the content SilverBullet would
--- instantiate for the destination page: its own frontmatter is dropped in
--- favor of the (optional) nested frontmatter it declares.
local function unwrap_template(content)
  local meta_frontmatter, body = content:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-\r?\n?(.*)$")
  if not meta_frontmatter or not meta_frontmatter:match("tags:%s*meta/template") then
    return content
  end
  local destination_frontmatter = nested_frontmatter(meta_frontmatter)
  if not destination_frontmatter then
    return body
  end
  return "---\n" .. destination_frontmatter .. "\n---\n" .. body
end

--- Evaluate the small subset of SilverBullet template expressions
--- (`${...}`) that can be resolved locally without a full expression
--- engine. Unsupported expressions are left untouched. `offset_days` is the
--- offset of the journal entry being created, so `${date.today()}` reflects
--- the entry's own date rather than the real "today".
local function evaluate_expressions(content, offset_days)
  local journal = config.get().journal
  local resolvers = {
    ["date%.today%(%)"] = function()
      return date_at(offset_days, journal.date_format)
    end,
    ["date%.tomorrow%(%)"] = function()
      return date_at(offset_days + 1, journal.date_format)
    end,
    ["date%.yesterday%(%)"] = function()
      return date_at(offset_days - 1, journal.date_format)
    end,
    ["config%.get%([\"']journal%.tag[\"']%)"] = function()
      return journal.tag or "journal"
    end,
  }
  return (
    content:gsub("%${%s*(.-)%s*}", function(expr)
      for pattern, resolve in pairs(resolvers) do
        if expr:match("^" .. pattern .. "$") then
          return resolve()
        end
      end
      log.warn(('journal template expression "%s" is not supported and was left unresolved'):format(expr))
      return "${" .. expr .. "}"
    end)
  )
end

--- Strip SilverBullet's `|^|` cursor placeholder, returning the remaining
--- content plus the (1-indexed line, 0-indexed col) position it marked.
local function strip_cursor_marker(content)
  local idx = content:find("|^|", 1, true)
  if not idx then
    return content, nil
  end
  local before = content:sub(1, idx - 1)
  local after = content:sub(idx + 3)
  local before_lines = vim.split(before, "\n", { plain = true })
  local line = #before_lines
  local col = #before_lines[line]
  return before .. after, { line, col }
end

--- Fetch the remote journal template page, falling back to the local
--- `journal.template` string if it cannot be read.
local function fetch_template(space_name)
  local journal = config.get().journal
  if not journal.template_page or journal.template_page == "" then
    return journal.template
  end
  local path, path_err = uri.page_path(journal.template_page)
  if not path then
    log.warn("invalid journal.template_page: " .. path_err)
    return journal.template
  end
  local result, read_err = fs.read(space_name, path)
  if not result then
    log.warn(
      ("could not fetch the remote journal template %q (%s); using the local fallback template"):format(
        journal.template_page,
        read_err
      )
    )
    return journal.template
  end
  return result.content
end

--- Fetch and render the journal template for `space_name`, returning the
--- rendered content plus an optional cursor position. `offset_days` is the
--- offset of the journal entry being created (0 = today, ...).
local function render_template(space_name, offset_days)
  local raw = fetch_template(space_name)
  if not raw or raw == "" then
    return nil
  end
  local content = unwrap_template(raw)
  content = evaluate_expressions(content, offset_days)
  return strip_cursor_marker(content)
end

local function content_lines(content)
  local trailing_newline = content:sub(-1) == "\n"
  local lines = vim.split(content, "\n", { plain = true })
  if trailing_newline then
    table.remove(lines)
  end
  if #lines == 0 then
    lines = { "" }
  end
  return lines
end

--- Insert the rendered template into a freshly created, still-empty
--- journal buffer.
local function apply_template(buf, space_name, offset_days)
  local buffer_state = state.get(buf)
  if not buffer_state or buffer_state.exists then
    return
  end
  local existing = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if #existing > 1 or (#existing == 1 and existing[1] ~= "") then
    return
  end
  local content, cursor = render_template(space_name, offset_days)
  if not content then
    return
  end
  local lines = content_lines(content)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modified = true
  if cursor then
    pcall(vim.api.nvim_win_set_cursor, 0, cursor)
  else
    pcall(vim.api.nvim_win_set_cursor, 0, { #lines, #lines[#lines] })
  end
end

--- Open (creating if necessary) the journal page for `offset_days` days
--- from today (0 = today, -1 = yesterday, 1 = tomorrow, ...). New pages are
--- seeded with the remote `journal.template_page` (falling back to the
--- local `journal.template` string when it cannot be fetched).
function M.open(space_name, offset_days)
  if not config.get().journal.enabled then
    log.error("SilverBullet journal is disabled; set journal.enabled = true to use it")
    return
  end
  offset_days = offset_days or 0
  local page = M.page_name(offset_days)
  buffer.open(space_name, page)
  apply_template(vim.api.nvim_get_current_buf(), space_name, offset_days)
end

return M
