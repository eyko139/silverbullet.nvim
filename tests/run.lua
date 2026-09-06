local function equal(expected, actual, label)
  if not vim.deep_equal(expected, actual) then
    error(("%s\nexpected: %s\nactual: %s"):format(label, vim.inspect(expected), vim.inspect(actual)))
  end
end

local uri = require("silverbullet.uri")
local links = require("silverbullet.links")
local runtime = require("silverbullet.client.runtime")
local log = require("silverbullet.log")

local path_cases = {
  "index.md",
  "Projects/Finnova.md",
  "Meeting Notes/Review.md",
  "ümlaut/Grüsse.md",
  "Page #1.md",
  "percent%page.md",
}
for _, path in ipairs(path_cases) do
  equal(path, assert(uri.normalize_path(path)), "normalizes " .. path)
  local buffer_uri = assert(uri.buffer_uri("test", path))
  equal(path, assert(uri.parse_buffer_uri(buffer_uri)).path, "round trips " .. path)
end
equal(nil, uri.normalize_path("../secret.md"), "rejects parent traversal")
equal(nil, uri.normalize_path("/absolute.md"), "rejects absolute paths")
equal("Page.md", uri.page_path("Page"), "adds markdown extension")
equal("Page.md", uri.page_path("Page.md"), "retains markdown extension")

equal({ page = "Page", alias = nil, heading = nil }, links.parse("Page"), "parses plain link")
equal({ page = "Page", alias = "Alias", heading = nil }, links.parse("Page|Alias"), "parses alias")
equal({ page = "Page", alias = nil, heading = "Heading" }, links.parse("Page#Heading"), "parses heading")
equal({ anchor = "$anchor", alias = nil }, links.parse("$anchor"), "parses anchor")
equal("Page", links.at_cursor("before [[Page]] after", 10).page, "finds cursor link")
local extracted = links.extract("[[One]] and [[Two|second]]")
equal(2, #extracted, "extracts multiple wiki links")
equal("Two", extracted[2].page, "extracts the second wiki-link target")

equal([["Page \"One\"\\line\n"]], runtime.literal('Page "One"\\line\n'), "serializes Lua literals")
equal("Authorization: <redacted>", log.redact("Authorization: Bearer secret"), "redacts authorization")
equal("Bearer <redacted>", log.redact("Bearer abc.def"), "redacts bearer token")

local picker = require("silverbullet.picker")
equal("builtin", picker.resolve_provider("builtin"), "selects builtin picker")
local provider_ok, provider_err = pcall(picker.resolve_provider, "invalid")
assert(not provider_ok and provider_err:find("unsupported picker provider", 1, true), "rejects invalid picker")

local port = assert(vim.env.SILVERBULLET_TEST_PORT, "test server port is missing")
require("silverbullet").setup({
  default_space = "test",
  spaces = {
    test = {
      url = "http://127.0.0.1:" .. port,
      auth = { token_env = "SILVERBULLET_TEST_TOKEN" },
    },
  },
})

equal(true, require("silverbullet.config").get().search.local_index.async, "enables asynchronous indexing by default")

local fs = require("silverbullet.client.fs")
local configured_space = require("silverbullet.config").space("test")
require("silverbullet.config").set_session_token("test", "test-token")
equal("test-token", require("silverbullet.config").resolve_token(configured_space), "uses session token override")
require("silverbullet.config").clear_session_token("test")
local files = assert(fs.list("test"))
equal(0, #files, "starts with an empty listing")

local first_meta = assert(fs.write("test", "Notes/Grüsse.md", "first\n", { create = true }))
local first = assert(fs.read("test", "Notes/Grüsse.md"))
equal("first\n", first.content, "reads written Unicode page")
assert(first.meta.etag or first_meta.etag, "server returned an ETag")

local old_etag = first.meta.etag
assert(fs.write("test", "Notes/Grüsse.md", "second\n", { etag = old_etag }))
local _, conflict_err, conflict_response = fs.write("test", "Notes/Grüsse.md", "stale\n", { etag = old_etag })
assert(conflict_err and conflict_response.status == 412, "stale ETag must conflict")

files = assert(fs.list("test"))
equal("Notes/Grüsse.md", files[1].name, "lists nested Unicode page")
assert(fs.delete("test", "Notes/Grüsse.md"))

assert(fs.write("test", "Target.md", "# Target\n"))
assert(fs.write("test", "Source.md", "A [[Target]] link\nUnique searchable phrase\n"))
local completion_buf = vim.api.nvim_get_current_buf()
require("silverbullet.state").set(completion_buf, { space = "test" })
vim.api.nvim_buf_set_lines(completion_buf, 0, -1, false, { "[[Tar" })
vim.api.nvim_win_set_cursor(0, { 1, 5 })
local completion_items = require("silverbullet.completion").omnifunc(0, "Tar")
equal("Target]]", completion_items[1].word, "completion closes wiki links")
vim.api.nvim_buf_set_lines(completion_buf, 0, -1, false, { "[[Tar]]" })
vim.api.nvim_win_set_cursor(0, { 1, 5 })
completion_items = require("silverbullet.completion").omnifunc(0, "Tar")
equal("Target", completion_items[1].word, "completion does not duplicate closing brackets")

local completion = require("silverbullet.completion")
equal(nil, completion.link_start("no link here", 13), "link_start finds nothing outside a wiki link")
equal(3, completion.link_start("A [[Tar", 7), "link_start locates the opening [[")
equal(nil, completion.link_start("A [[Tar]]", 9), "link_start ignores a closed wiki link")

local cmp_silverbullet = require("cmp_silverbullet")
local cmp_items
cmp_silverbullet.new():complete({
  context = {
    bufnr = completion_buf,
    cursor_before_line = "A [[Tar",
    cursor_after_line = "",
    cursor = { row = 1, col = 7 },
  },
}, function(response)
  cmp_items = response.items
end)
equal(1, #cmp_items, "cmp source finds one matching page")
equal("Target]]", cmp_items[1].textEdit.newText, "cmp source closes the wiki link")
equal(4, cmp_items[1].textEdit.range.start.character, "cmp source textEdit starts right after [[")
equal(7, cmp_items[1].textEdit.range["end"].character, "cmp source textEdit ends at the cursor")

local blink_silverbullet = require("silverbullet.blink_source")
local blink_items
blink_silverbullet.new():get_completions({
  bufnr = completion_buf,
  line = "A [[Tar",
  pos = { row = 0, col = 7 },
}, function(response)
  blink_items = response.items
end)
equal(1, #blink_items, "blink source finds one matching page")
equal("Target]]", blink_items[1].textEdit.newText, "blink source closes the wiki link")
equal(4, blink_items[1].textEdit.range.start.character, "blink source textEdit starts right after [[")
equal(7, blink_items[1].textEdit.range["end"].character, "blink source textEdit ends at the cursor")

-- Older/newer blink.cmp releases have used different context field names for
-- the cursor position (or omitted `pos` entirely); the source must still
-- work by falling back to the deprecated array-style `cursor` field or the
-- window cursor.
vim.api.nvim_buf_set_lines(completion_buf, 0, -1, false, { "A [[Tar" })
vim.api.nvim_win_set_cursor(0, { 1, 7 })
local blink_items_no_pos
blink_silverbullet.new():get_completions({
  bufnr = completion_buf,
  line = "A [[Tar",
  cursor = { 1, 7 },
}, function(response)
  blink_items_no_pos = response.items
end)
equal(1, #blink_items_no_pos, "blink source falls back to the deprecated cursor field")
equal("Target]]", blink_items_no_pos[1].textEdit.newText, "blink source fallback closes the wiki link")

local blink_items_no_ctx_fields
blink_silverbullet.new():get_completions({
  bufnr = completion_buf,
}, function(response)
  blink_items_no_ctx_fields = response.items
end)
equal(1, #blink_items_no_ctx_fields, "blink source falls back to the window cursor and current line")

local search = require("silverbullet.search")
assert(fs.write("test", "Library/Std/Sample.md", "Unique searchable phrase in a library page\n"))
require("silverbullet.state").invalidate_pages("test")
require("silverbullet.state").invalidate_search_index("test")
equal(true, search.is_builtin("Library/Std/Sample.md"), "treats Library pages as built-in")
equal(false, search.is_builtin("Source.md"), "treats regular pages as user content")
local matches = assert(search.full_text("test", "searchable phrase"))
equal(1, #matches, "finds text across remote pages")
equal("Source.md", matches[1].path, "returns the matching page")
equal(2, matches[1].lnum, "returns the matching line")
local all_matches = assert(search.full_text("test", "searchable phrase", { include_builtin = true }))
equal(2, #all_matches, "searching everything includes built-in pages")
local backlinks = assert(search.backlinks("test", "Target.md"))
equal(1, #backlinks, "finds backlinks across remote pages")
equal("Source.md", backlinks[1].path, "returns backlink source page")
equal(1, backlinks[1].lnum, "returns backlink source line")

require("silverbullet.state").invalidate_search_index("test")
local async_matches
local async_failures
search.full_text_async("test", "searchable phrase", nil, function(items, err, failures)
  assert(not err, err)
  async_matches = items
  async_failures = failures
end)
assert(
  vim.wait(5000, function()
    return async_matches ~= nil
  end),
  "asynchronous search completed"
)
equal(1, #async_matches, "asynchronous search finds text across remote pages")
equal(0, #async_failures, "asynchronous search has no indexing failures")
local async_all_matches
search.full_text_async("test", "searchable phrase", { include_builtin = true }, function(items, err)
  assert(not err, err)
  async_all_matches = items
end)
assert(
  vim.wait(5000, function()
    return async_all_matches ~= nil
  end),
  "asynchronous search including built-ins completed"
)
equal(2, #async_all_matches, "asynchronous search can include built-in pages")
assert(fs.delete("test", "Library/Std/Sample.md"))
require("silverbullet.state").invalidate_pages("test")
local async_backlinks
search.backlinks_async("test", "Target.md", nil, function(items, err)
  assert(not err, err)
  async_backlinks = items
end)
assert(
  vim.wait(5000, function()
    return async_backlinks ~= nil
  end),
  "asynchronous backlink lookup completed"
)
equal(1, #async_backlinks, "asynchronous backlink lookup finds source pages")

require("silverbullet.state").invalidate_search_index("test")
require("silverbullet.state").invalidate_content("test")
local indexed_read_count = 0
local indexed_fs_read = fs.read
fs.read = function(...)
  indexed_read_count = indexed_read_count + 1
  return indexed_fs_read(...)
end
assert(search.full_text("test", "Target"))
local initial_read_count = indexed_read_count
assert(initial_read_count > 0, "initial index downloads page content")
assert(search.full_text("test", "Target"))
equal(initial_read_count, indexed_read_count, "unchanged index avoids repeated page reads")
assert(fs.write("test", "Source.md", "A [[Target]] link\nUpdated searchable phrase with more text\n"))
require("silverbullet.state").invalidate_pages("test")
assert(search.full_text("test", "updated searchable"))
equal(initial_read_count + 1, indexed_read_count, "refreshes only the changed page")
fs.read = indexed_fs_read

local original_page_list = require("silverbullet.pages").list
local original_fs_read = fs.read
require("silverbullet.pages").list = function()
  return {
    { path = "Target.md", display = "Target", meta = {} },
    { path = "Missing.md", display = "Missing", meta = {} },
  }
end
fs.read = function(space_name, path)
  if path == "Missing.md" then
    return nil, ""
  end
  return original_fs_read(space_name, path)
end
require("silverbullet.state").invalidate_content("test")
local partial_documents, partial_err, failures = search.documents("test", { refresh = true })
assert(partial_documents and not partial_err, "continues indexing after one page fails")
equal(1, #partial_documents, "keeps successfully indexed pages")
equal(1, #failures, "reports skipped pages")
assert(search.failure_message(failures):find("unknown read failure", 1, true), "fills empty transport errors")
require("silverbullet.pages").list = original_page_list
fs.read = original_fs_read
require("silverbullet.state").invalidate_content("test")
require("silverbullet.state").invalidate_search_index("test")

require("silverbullet.buffer").open("test", "Buffer Page")
local buf = vim.api.nvim_get_current_buf()
local buffer_state = assert(require("silverbullet.state").get(buf))
equal("Buffer Page.md", buffer_state.path, "opens a virtual page buffer")
vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "buffer body" })
vim.bo[buf].endofline = false
vim.cmd.write()
equal("buffer body", assert(fs.read("test", "Buffer Page.md")).content, "writes through BufWriteCmd")
assert(fs.delete("test", "Buffer Page.md"))
assert(fs.delete("test", "Source.md"))
assert(fs.delete("test", "Target.md"))

local journal = require("silverbullet.journal")
local today_name = journal.page_name(0)
assert(today_name:match("^Journal/%d%d%d%d%-%d%d%-%d%d$"), "builds default journal page name")
local tomorrow_name = journal.page_name(1)
assert(tomorrow_name ~= today_name, "offsets the journal page name by a day")

-- No remote template page exists yet, so opening today's journal page must
-- fall back to the local `journal.template` string.
journal.open("test", 0)
local journal_buf = vim.api.nvim_get_current_buf()
local journal_state = assert(require("silverbullet.state").get(journal_buf))
equal(today_name .. ".md", journal_state.path, "opens today's journal page")
local journal_lines = vim.api.nvim_buf_get_lines(journal_buf, 0, -1, false)
equal({ "#journal", "" }, journal_lines, "falls back to the local template when none is remote")
assert(vim.bo[journal_buf].modified, "marks the templated journal buffer as modified")
vim.cmd.write()
equal("#journal\n", assert(fs.read("test", today_name .. ".md")).content, "writes the fallback-templated journal page")

journal.open("test", 0)
equal(vim.api.nvim_get_current_buf(), journal_buf, "reopens the same journal buffer")
journal_lines = vim.api.nvim_buf_get_lines(journal_buf, 0, -1, false)
equal({ "#journal" }, journal_lines, "does not re-apply the template to an existing page")
assert(fs.delete("test", today_name .. ".md"))

-- Publish a remote `tags: meta/template` journal template, mirroring
-- SilverBullet's own Library/Std/Journal/Template, and confirm it is
-- fetched, its meta frontmatter unwrapped, its expressions evaluated, and
-- its `|^|` cursor placeholder consumed.
assert(fs.write(
  "test",
  "Library/Std/Journal/Template.md",
  table.concat({
    "---",
    "tags: meta/template",
    "frontmatter: |",
    "  tags: journal",
    "  date: ${date.today()}",
    "---",
    "# Journal",
    "",
    "* |^|",
  }, "\n")
))

local template_name = journal.page_name(2)
journal.open("test", 2)
local template_buf = vim.api.nvim_get_current_buf()
local template_state = assert(require("silverbullet.state").get(template_buf))
equal(template_name .. ".md", template_state.path, "opens the offset journal page")
local template_lines = vim.api.nvim_buf_get_lines(template_buf, 0, -1, false)
equal(7, #template_lines, "unwraps the template's meta frontmatter")
equal("tags: journal", template_lines[2], "keeps the nested destination frontmatter")
assert(template_lines[3]:match("^date: %d%d%d%d%-%d%d%-%d%d$"), "evaluates ${date.today()}")
equal(
  "date: " .. template_name:match("^Journal/(.+)$"),
  template_lines[3],
  "${date.today()} reflects the entry's own date, not the real today, for an offset entry"
)
equal("* ", template_lines[7], "strips the |^| cursor placeholder")
equal({ 7, 1 }, vim.api.nvim_win_get_cursor(0), "places the cursor at the |^| marker")
assert(vim.bo[template_buf].modified, "marks the remote-templated journal buffer as modified")
vim.cmd.write()

assert(fs.delete("test", template_name .. ".md"))
assert(fs.delete("test", "Library/Std/Journal/Template.md"))

print("silverbullet.nvim tests passed")
