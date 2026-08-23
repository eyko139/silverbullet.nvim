-- Registers the opt-in nvim-cmp source for SilverBullet wiki links when
-- both silverbullet.nvim and nvim-cmp are installed. This only makes the
-- source available; add { name = "silverbullet" } to your own cmp sources
-- list to actually use it.
local ok, cmp = pcall(require, "cmp")
if not ok then
  return
end

cmp.register_source("silverbullet", require("cmp_silverbullet").new())
