return {
        "lopi-py/luau-lsp.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        ft = { "luau" },
        opts = {
                platform = { type = "roblox" }, -- pulls Roblox global types
                types = {
                        roblox_security_level = "PluginSecurity",
                },
                sourcemap = {
                        enabled = true,
                        autogenerate = true, -- runs rojo sourcemap for you
                        rojo_project_file = "scripts.project.json",
                },
                server = {
                        settings = {
                                ["luau-lsp"] = {
                                        completion = { imports = { enabled = true } }, -- auto-require
                                },
                        },
                },
        },
}
