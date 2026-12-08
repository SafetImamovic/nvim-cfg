return {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        opts = {
                -- Use treesitter to skip pairing inside strings and comments.
                check_ts = true,
                -- Typing `{<CR>` between a pair puts the closing brace on its own line (Allman-friendly).
                map_cr = true,
                fast_wrap = {},
        },
}
