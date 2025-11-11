---@class PluginConfig

local M = {}

local default_config = {
    scan_depth = 12,
    languages = {
        cpp = {
            template_dirs = {
                "/Users/zhisu/dev/algotpl.nvim/templates/cpp/"
            },
            file_glob = { "*.h", "*.hpp", "*.hh" },
        },
        python = {
            template_dirs = {
                "/Users/zhisu/dev/algotpl.nvim/templates/python/"
            },
            file_glob = { "*.py" },
        },
    },
    ui = { title = "Templates" },
    logging = { level = "info" }
}

local current = vim.deepcopy(default_config)
function M.setup(opts)
    if opts then
        current = vim.tbl_deep_extend("force", current, opts)
    end
end

function M.get()
    return current
end

return M
