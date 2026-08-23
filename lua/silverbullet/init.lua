local M = {}

function M.setup(opts)
  require("silverbullet.state").init()
  require("silverbullet.config").setup(opts)
  require("silverbullet.commands").setup()
end

function M.open(page, space)
  return require("silverbullet.buffer").open(space, page)
end

function M.find(space)
  return require("silverbullet.picker").find(space)
end

function M.search(query, space)
  return require("silverbullet.picker").search(space, query)
end

function M.journal(space, offset_days)
  return require("silverbullet.journal").open(space, offset_days)
end

return M
