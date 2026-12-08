return {
        "folke/snacks.nvim",
        lazy = false,
        priority = 1000,
        opts = {
                bigfile = { enabled = false },
                picker = {
                        enabled = true,
                        sources = {
                                files = { hidden = true },
                                grep = { hidden = true },
                        },
                },
        },
}
