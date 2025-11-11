local M = {}
local cfg = require("algotpl.config")
local levels = { error=1, warn=2, info=3, debug=4 }
local function allow(k)
  local cur = (cfg.get().logging.level or "info")
  return levels[k] <= (levels[cur] or 3)
end
for k,_ in pairs(levels) do
  M[k] = function(msg) if allow(k) then vim.notify("[algotpl] "..msg, vim.log.levels[k:upper()]) end end
end
return M
