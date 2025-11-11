local A = {}

A.filetypes = { "python" }
A.file_glob = { "*.py" }

local function read(path)
    local f = io.open(path, "r"); if not f then return end
    local s = f:read("*a"); f:close(); return s
end

local function ntext(node, src)
    local ok, txt = pcall(vim.treesitter.get_node_text, node, src, { lang = "python" })
    if ok then return txt end
    local srow, scol, erow, ecol = node:range()
    local lines = vim.split(src, "\n", { plain = true })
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
    local src = read(path); if not src or src == "" then return {} end
    local okp, parser = pcall(vim.treesitter.get_string_parser, src, "python"); if not okp then return {} end
    local root = parser:parse()[1]:root()
    local qtxt = [[
    (function_definition) @func
    (class_definition) @class
  ]]
    local okq, query = pcall(vim.treesitter.query.parse, "python", qtxt); if not okq then return {} end
    local out = {}
    for id, node in query:iter_captures(root, src, 0, -1) do
        local cap = query.captures[id]
        local text = ntext(node, src)
        local label
        if cap == "func" then
            label = "[def] " .. (text:match("^%s*def%s+([%w_]+)") or "def")
        else
            label = "[class] " .. (text:match("^%s*class%s+([%w_]+)") or "class")
        end
        table.insert(out, { label = label .. "  —  " .. path, snippet = text, path = path })
    end
    return out
end

-- Insert after: shebang / encoding comment / module docstring / import statements
local function after_imports_ts(bufnr)
    local okp, parser = pcall(vim.treesitter.get_parser, bufnr, "python"); if not okp then return nil end
    local root = parser:parse()[1]:root()
    local last = nil
    for ch in root:iter_children() do
        if not ch:named() then goto continue end
        local t = ch:type()
        if t == "expression_statement" then
            local first = ch:named_child(0)
            if first and first:type() == "string" then
                local _, _, er, _ = ch:range(); last = er; goto continue
            else
                break
            end
        elseif t == "import_statement" or t == "import_from_statement" then
            local _, _, er, _ = ch:range(); last = er; goto continue
        elseif t == "comment" then
            local _, _, er, _ = ch:range(); last = er; goto continue
        else
            break
        end
        ::continue::
    end
    return last and (last + 2) or 1
end

local function after_imports_line(bufnr)
    local ls = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local i, last = 1, nil
    local function sw(s, p) return s and s:match("^" .. p) end
    local function blank(s) return s and s:match("^%s*$") end
    -- shebang
    if sw(ls[i], "#!") then
        last = i; i = i + 1
    end
    -- encoding
    if sw(ls[i], "#%s*.-coding[:=]") then
        last = i; i = i + 1
    end
    -- skip leading comments/blank (docstring is TS-handled path)
    while ls[i] and (blank(ls[i]) or sw(ls[i], "%s*#")) do i = i + 1 end
    -- naive one-line docstring
    if sw(ls[i], "%s*[ruRU]?[\"']") then
        last = i; i = i + 1
    end
    -- imports (with blank/comment interleave)
    while ls[i] and (sw(ls[i], "%s*from%s+") or sw(ls[i], "%s*import%s+") or blank(ls[i]) or sw(ls[i], "%s*#")) do
        last = i; i = i + 1
    end
    return last and (last + 1) or 1
end

function A.insert_snippet_into_current_buffer(snippet)
  local bufnr = vim.api.nvim_get_current_buf()
  local where = after_imports_ts(bufnr) or after_imports_line(bufnr)

  -- how many blank lines you want before and after
  local before_blanks = 2  -- after imports, before snippet
  local after_blanks  = 1  -- after snippet

  local prefix = {}
  for _ = 1, before_blanks do table.insert(prefix, "") end

  local snippet_lines = vim.split(snippet, "\n", { plain = true })

  local suffix = {}
  for _ = 1, after_blanks do table.insert(suffix, "") end

  -- combine them: two blank lines before, snippet, one blank after
  local block = vim.list_extend(vim.list_extend(prefix, snippet_lines), suffix)

  vim.api.nvim_buf_set_lines(bufnr, where - 1, where - 1, false, block)
end

return A
