local M = {}

-- simple glob to Lua pattern ("*.hpp" -> "^.*%.hpp$")
local function glob_to_lua(p)
  return "^" .. p:gsub("(%W)","%%%1"):gsub("%%%*",".-") .. "$"
end

local function matches(name, globs)
  for _, g in ipairs(globs or {}) do
    if name:match(glob_to_lua(g)) then return true end
  end
  return false
end

local function scan_one_dir(dir, globs, depth, out, cur)
  cur = cur or 0
  if depth and cur > depth then return end
  local fd = vim.loop.fs_scandir(dir)
  if not fd then return end
  while true do
    local name, t = vim.loop.fs_scandir_next(fd)
    if not name then break end
    local path = (dir:sub(-1) == "/" and dir or (dir.."/")) .. name
    if t == "file" then
      if matches(name, globs) then table.insert(out, path) end
    elseif t == "directory" then
      scan_one_dir(path, globs, depth, out, cur + 1)
    end
  end
end

function M.scan_many(dirs, globs, depth)
  local out = {}
  for _, d in ipairs(dirs or {}) do
    local st = vim.loop.fs_stat(d)
    if st and st.type == "directory" then
      scan_one_dir(d, globs, depth, out, 0)
    end
  end
  return out
end

return M
