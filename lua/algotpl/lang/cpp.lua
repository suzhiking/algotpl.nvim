local A = {}

A.filetypes = { "cpp", "c", "objcxx", "cuda", "hpp", "cpphdr" }
A.file_glob = { "*.h", "*.hpp", "*.hh" }

local function read(path)
  local f = io.open(path, "r"); if not f then return end
  local s = f:read("*a"); f:close(); return s
end

local function ntext(node, src)
  local ok, txt = pcall(vim.treesitter.get_node_text, node, src, { lang="cpp" })
  if ok then return txt end
  local srow, scol, erow, ecol = node:range()
  local lines = vim.split(src, "\n", {plain=true})
  local out = {}
  for i = srow + 1, erow + 1 do
    local line = lines[i]
    if i == srow + 1 and i == erow + 1 then
      table.insert(out, string.sub(line, scol + 1, ecol))
    elseif i == srow + 1 then
      table.insert(out, string.sub(line, scol + 1))
    elseif i == erow + 1 then
      table.insert(out, string.sub(line, 1, ecol))
    else
      table.insert(out, line)
    end
  end
  return table.concat(out, "\n")
end

function A.extract_items_from_file(path)
  local src = read(path); if not src or src=="" then return {} end
  local okp, parser = pcall(vim.treesitter.get_string_parser, src, "cpp"); if not okp then return {} end
  local root = parser:parse()[1]:root()
  local qtxt = [[
    (function_definition) @func_def
    (declaration declarator:(function_declarator) @func_decl) @decl
    (class_specifier) @class
    (struct_specifier) @struct
  ]]
  local okq, query = pcall(vim.treesitter.query.parse, "cpp", qtxt); if not okq then return {} end
  local out = {}
  for id, node in query:iter_captures(root, src, 0, -1) do
    local cap = query.captures[id]
    if cap=="func_def" or cap=="func_decl" or cap=="class" or cap=="struct" then
      local text = ntext(node, src)
      local label
      if cap=="func_def"  then label = "[def] "..(text:match("([^\n]+)") or "function")
      elseif cap=="func_decl" then label = "[decl] "..(text:match("([^\n]+);") or "prototype;")
      elseif cap=="class" then label = "[class] "..(text:match("^%s*class%s+([%w_:%d]+)") or "class")
      else label = "[struct] "..(text:match("^%s*struct%s+([%w_:%d]+)") or "struct") end
      table.insert(out, { label = label.."  —  "..path, snippet = text, path = path })
    end
  end
  return out
end

-- Insert after header guards / #pragma once / includes
local function after_includes_ts(bufnr)
  local okp, parser = pcall(vim.treesitter.get_parser, bufnr, "cpp")
  if not okp then return nil end
  local root = parser:parse()[1]:root()
  local allowed = {
    comment=true,
    preproc_include=true, preproc_call=true, -- #include, #pragma once
    preproc_def=true, preproc_function_def=true,
    preproc_if=true, preproc_ifdef=true, preproc_ifndef=true,
    preproc_else=true, preproc_elif=true, preproc_endif=true,
  }
  local last = nil
  for ch in root:iter_children() do
    if ch:named() then
      local t = ch:type()
      if allowed[t] then
        local _,_,er,_=ch:range(); last=er
      else break end
    end
  end
  return last and (last+2) or 1
end

local function after_includes_line(bufnr)
  local ls = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local inblock, last = false, nil
  local function blank(s) return s:match("^%s*$") end
  local function linec(s) return s:match("^%s*//") end
  local function startb(s) return s:match("^%s*/%*") end
  local function endb(s) return s:match("%*/") end
  local function include(s) return s:match("^%s*#%s*include%s*[<\"].*[>\"]") or s:match("^%s*#%s*import%s*[<\"].*[>\"]") end
  local function guardish(s) return s:match("^%s*#%s*pragma%s+once") or s:match("^%s*#%s*ifndef%s+[%w_]+") or s:match("^%s*#%s*define%s+[%w_]+") end
  for i,raw in ipairs(ls) do
    local s=raw
    if inblock then if endb(s) then inblock=false end
    elseif startb(s) then inblock=true
    elseif blank(s) or linec(s) then
    elseif include(s) then last=i
    elseif guardish(s) then last= last or i
    else break end
  end
  return last and (last+1) or 1
end

function A.insert_snippet_into_current_buffer(snippet)
  local bufnr = vim.api.nvim_get_current_buf()
  local where = after_includes_ts(bufnr) or after_includes_line(bufnr)
  local block = {}
  for line in (snippet.."\n"):gmatch("([^\n]*)\n") do table.insert(block, line) end
  table.insert(block, "")
  vim.api.nvim_buf_set_lines(bufnr, where-1, where-1, false, block)
end

return A
