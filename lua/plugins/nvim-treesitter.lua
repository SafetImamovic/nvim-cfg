return {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        lazy = false,
        build = ":TSUpdate",
        config = function()
                require("nvim-treesitter").install({
                        "lua",
                        "vim",
                        "vimdoc",
                        "rust",
                        "javascript",
                        "typescript",
                        "tsx",
                        "python",
                        "c",
                        "cpp",
                        "json",
                        "yaml",
                        "toml",
                        "html",
                        "css",
                        "bash",
                        "markdown",
                        "markdown_inline",
                        "asm",
                        "regex",
                        "java",
                        "groovy",
                        "properties",
                        "c_sharp",
                })

                vim.api.nvim_create_autocmd("FileType", {
                        pattern = {
                                "lua",
                                "vim",
                                "rust",
                                "javascript",
                                "typescript",
                                "tsx",
                                "python",
                                "c",
                                "cpp",
                                "json",
                                "yaml",
                                "toml",
                                "html",
                                "css",
                                "bash",
                                "sh",
                                "markdown",
                                "asm",
                                "java",
                                "groovy",
                                "jproperties",
                                "cs",
                        },
                        callback = function(args)
                                local ok, _ = pcall(vim.treesitter.start, args.buf)
                                -- C# keeps the runtime GetCSIndent (cindent-based, see after/ftplugin/cs.lua).
                                if ok and args.match ~= "cs" then
                                        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                                end
                        end,
                })
        end,
}
