return {
        "stevearc/oil.nvim",
        ---@module 'oil'
        ---@type oil.SetupOpts
        opts = {
                win_options = {
                        signcolumn = "yes:2",
                },
                view_options = {
                        -- Show files and directories that start with "."
                        show_hidden = true,
                },
        },
        -- Optional dependencies
        dependencies = { { "nvim-mini/mini.icons", opts = {} } },
        keys = {
                {
                        "<C-n>",
                        function()
                                require("oil").open()
                        end,
                        desc = "Open parent directory",
                },
        },
}
