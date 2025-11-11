-- lua/multitpl/init.lua
local cfg = require("algotpl.config")
local reg = require("algotpl.lang.registry")
local pick = require("algotpl.picker")
local log = require("algotpl.config")
local fs  = require("algotpl.fs")

local M = {}

function M.setup(opts)
  cfg.setup(opts)
  vim.api.nvim_create_user_command("TplInsert", M.pick_and_insert, {})
end

function M.pick_and_insert()
  local ft = vim.bo.filetype
  local adapter = reg.for_filetype(ft)
  if not adapter then
    return log.warn("No adapter for filetype: " .. ft)
  end

  local langcfg = cfg.get().languages[adapter.name]
  local roots = langcfg.template_dirs or { adapter.default_dir }
  local globs = langcfg.file_glob or adapter.file_glob
  local files = fs.scan_many(roots, globs, cfg.get().scan_depth)

  local items = {}
  for _, f in ipairs(files) do
    local extracted = adapter.extract_items_from_file(f)
    for _, it in ipairs(extracted) do
      it.lang = adapter.name
      table.insert(items, it)
    end
  end

  if #items == 0 then
    return log.info(("No snippets found under %s"):format(table.concat(roots, ", ")))
  end

  table.sort(items, function(a,b) return a.label < b.label end)
  pick.choose(items, function(choice)
    if choice then adapter.insert_snippet_into_current_buffer(choice.snippet) end
  end)
end

return M
