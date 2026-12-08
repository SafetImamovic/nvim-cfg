local map = vim.keymap.set

-- Clear highlights on search when pressing <Esc> in normal mode
map("n", "<Esc>", "<cmd>nohlsearch<CR>")

map("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })

-- Pickers
map("n", "<leader>ff", function()
        Snacks.picker.files()
end, { desc = "[F]ind [F]iles" })
map("n", "<leader>fg", function()
        Snacks.picker.grep()
end, { desc = "[F]ind by [G]rep" })
map("n", "<leader>fb", function()
        Snacks.picker.buffers()
end, { desc = "[F]ind [B]uffers" })
map("n", "<leader>fh", function()
        Snacks.picker.help()
end, { desc = "[F]ind [H]elp" })
map("n", "<leader>fd", function()
        Snacks.picker.diagnostics()
end, { desc = "[F]ind [D]iagnostics" })
map("n", "<leader>fr", function()
        Snacks.picker.lsp_references()
end, { desc = "[F]ind [R]eferences" })
map("n", "<leader>ft", function()
        Snacks.picker.colorschemes()
end, { desc = "[F]ind [T]heme" })

-- Window navigation
local keys = { "h", "j", "k", "l" }
local size = { "<", "-", "+", ">" }

local function navigation(arr_1, arr_2, key_1, key_2)
        if #arr_1 ~= #arr_2 then
                print("keymaps.lua: navigation: The array sizes aren't the same.")
                return
        end

        for i = 1, #arr_1 do
                map("n", "<" .. key_1 .. "-" .. arr_1[i] .. ">", "<" .. key_2 .. "-w>" .. arr_2[i])
        end
end

navigation(keys, keys, "C", "C")
navigation(keys, size, "A", "C")

-- Insert mode: CTRL+Backspace deletes previous word (terminals may send <C-H>)
map("i", "<C-BS>", "<C-W>", { desc = "Delete previous word" })
map("i", "<C-H>", "<C-W>", { desc = "Delete previous word" })
