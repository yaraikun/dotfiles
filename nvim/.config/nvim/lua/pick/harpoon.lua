local pick = require("mini.pick")

local M = {}

local function get_item_location(item)
    if type(item) == "table" then
        local buf_id = item.bufnr or item.buf_id or item.buf
        local path = item.path
        if not path and type(buf_id) == "number" and vim.api.nvim_buf_is_valid(buf_id) then
            path = vim.api.nvim_buf_get_name(buf_id)
        end
        if type(path) == "string" and path ~= "" then
            return path, item.lnum, item.col
        end
        return nil
    end

    if type(item) == "string" and item ~= "" then
        local from, lnum, col = item:match("()%z(%d+)%z?(%d*)%z?.*$")
        local path = from and item:sub(1, from - 1) or item
        if path ~= "" then
            return path, tonumber(lnum), tonumber(col)
        end
    end

    return nil
end

function M.add_marked()
    local matches = pick.get_picker_matches()
    local marked = matches and matches.marked or {}
    if #marked == 0 then
        return false
    end

    local list = require("plugins.harpoon").get():list()

    for _, item in ipairs(marked) do
        local path, lnum, col = get_item_location(item)
        if path and vim.fn.isdirectory(path) == 0 then
            list:add({
                value = vim.fn.fnamemodify(path, ":."),
                context = {
                    row = lnum or 1,
                    col = col and math.max(0, col - 1) or 0,
                },
            })
        end
    end

    return true
end

return M
