-- lua/algotpl/lang/registry.lua
local ADAPTERS = {
  cpp    = require("algotpl.lang.cpp"),
  python = require("algotpl.lang.python"),
}

local M = {}

function M.get(name)
  return ADAPTERS[name]
end

function M.for_filetype(ft)
  for name, adapter in pairs(ADAPTERS) do
    if type(adapter) == "table" and adapter.filetypes then
      for _, a_ft in ipairs(adapter.filetypes) do
        if a_ft == ft then
          adapter.name = name
          return adapter
        end
      end
    end
  end
  return nil
end

return M
