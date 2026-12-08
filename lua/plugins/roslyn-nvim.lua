return {
        "seblyng/roslyn.nvim",
        ft = "cs",
        dependencies = {
                "mason-org/mason.nvim",
                "saghen/blink.cmp",
        },
        opts = {
                -- Let the server watch files itself. Neovim's watcher prints
                -- "watch.watch: ENOENT" when Roslyn registers paths that do not exist.
                filewatching = "roslyn",
        },
        config = function(_, opts)
                -- blink only adds its capabilities to vim.lsp.config("*") once it has loaded,
                -- which is after roslyn starts when nvim is opened directly on a .cs file.
                vim.lsp.config("roslyn", {
                        capabilities = require("blink.cmp").get_lsp_capabilities(),
                        settings = {
                                ["csharp|completion"] = {
                                        dotnet_show_completion_items_from_unimported_namespaces = true,
                                        dotnet_show_name_completion_suggestions = true,
                                },
                                ["csharp|inlay_hints"] = {
                                        csharp_enable_inlay_hints_for_implicit_object_creation = true,
                                        csharp_enable_inlay_hints_for_implicit_variable_types = true,
                                        csharp_enable_inlay_hints_for_lambda_parameter_types = true,
                                        csharp_enable_inlay_hints_for_types = true,
                                        dotnet_enable_inlay_hints_for_parameters = true,
                                        dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
                                        dotnet_suppress_inlay_hints_for_parameters_that_match_method_intent = true,
                                },
                                ["csharp|symbol_search"] = {
                                        dotnet_search_reference_assemblies = true,
                                },
                        },
                })
                require("roslyn").setup(opts)
        end,
}
