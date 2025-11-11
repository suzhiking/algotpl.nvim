local M = {}
local cfg = require("algotpl.config")

function M.choose(items, cb)
  vim.ui.select(
    items,
    {
      prompt = cfg.get().ui.title,
      format_item = function(it) return "("..it.lang..") "..it.label end,
    },
    cb
  )
end

return M
