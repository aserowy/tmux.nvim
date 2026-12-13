---@diagnostic disable: duplicate-set-field
describe("copy.setup register keymaps", function()
    local copy
    local options
    local tmux
    local maps = {}

    -- resolves typed keys against the registered maps like nvim does (longest
    -- lhs wins) and returns the keys that end up being fed
    local function feed(mode, keys)
        local lhs = ""
        for key, _ in pairs(maps[mode]) do
            if keys:sub(1, #key) == key and #key > #lhs then
                lhs = key
            end
        end
        if lhs == "" then
            return keys
        end
        local passed_key = maps[mode][lhs]:match('sync_registers%("(.*)"%)')
        return copy.sync_registers(passed_key) .. keys:sub(#lhs + 1)
    end

    setup(function()
        require("spec.tmux.mocks.log_mock").setup()
        require("spec.tmux.mocks.tmux_mock").setup("3.2a")

        _G.vim = {
            api = {
                nvim_set_keymap = function(mode, lhs, rhs)
                    maps[mode] = maps[mode] or {}
                    maps[mode][lhs] = rhs
                end,
                nvim_replace_termcodes = function(str)
                    return str
                end,
            },
            cmd = function() end,
            g = {},
        }

        copy = require("tmux.copy")
        options = require("tmux.configuration.options")
        tmux = require("tmux.wrapper.tmux")
    end)

    before_each(function()
        maps = {}
        options.copy_sync.enable = true
        tmux.get_buffer_names = function()
            return {}
        end
        copy.setup()
    end)

    it("keeps plain C-r literal", function()
        assert.are.same("<C-r><C-r>a", feed("i", "<C-r>a"))
        assert.are.same("<C-r><C-r>a", feed("c", "<C-r>a"))
    end)

    it("keeps C-r C-r, C-r C-o and C-r C-p in insert mode", function()
        assert.are.same('<C-r><C-r>"', feed("i", '<C-r><C-r>"'))
        assert.are.same('<C-r><C-o>"', feed("i", '<C-r><C-o>"'))
        assert.are.same('<C-r><C-p>"', feed("i", '<C-r><C-p>"'))
    end)

    it("keeps C-r C-r and C-r C-o in command-line mode", function()
        assert.are.same('<C-r><C-r>"', feed("c", '<C-r><C-r>"'))
        assert.are.same('<C-r><C-o>"', feed("c", '<C-r><C-o>"'))
    end)

    it("inserts the path under the cursor literally for C-r C-p in command-line mode", function()
        assert.are.same("<C-r><C-r><C-p>", feed("c", "<C-r><C-p>"))
    end)
end)
