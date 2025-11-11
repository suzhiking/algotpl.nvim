local M = {
  cpp    = require("algotpl.lang.cpp"),
  python = require("algotpl.lang.python"),
}
function M.get(name) return M[name] end
return M
