return { -- Autocompletion
        "saghen/blink.cmp",
        event = "InsertEnter",
        version = "1.*",
        dependencies = {
                {
                        "L3MON4D3/LuaSnip",
                        version = "2.*",
                        build = (function()
                                -- jsregexp build step does not work on most Windows setups.
                                if vim.fn.has("win32") == 1 or vim.fn.executable("make") == 0 then
                                        return
                                end
                                return "make install_jsregexp"
                        end)(),
                        opts = {},
                },
                -- Loaded first so blink's <Enter> fallback reaches the autopairs <CR> mapping.
                "windwp/nvim-autopairs",
                "folke/lazydev.nvim",
                "Exafunction/codeium.nvim",
        },
        --- @module 'blink.cmp'
        --- @type blink.cmp.Config
        opts = {
                keymap = {
                        preset = "default",
                        ["<Tab>"] = { "select_next", "fallback" },
                        ["<S-Tab>"] = { "select_prev", "fallback" },
                        ["<Enter>"] = { "accept", "fallback" },
                },

                appearance = {
                        nerd_font_variant = "mono",
                },

                completion = {
                        documentation = { auto_show = true, auto_show_delay_ms = 500 },
                },

                sources = {
                        default = { "lsp", "path", "snippets", "lazydev" },
                        providers = {
                                lazydev = { module = "lazydev.integrations.blink", score_offset = 100 },
                                -- codeium = { name = 'Codeium', module = 'codeium.blink', async = true },
                        },
                },

                snippets = { preset = "luasnip" },

                fuzzy = { implementation = "prefer_rust_with_warning" },

                signature = { enabled = true },
        },
}
