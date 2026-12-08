return {
        {
                "neovim/nvim-lspconfig",
                event = "VeryLazy",
                dependencies = {
                        -- Options (extra registries) live in mason.lua.
                        "mason-org/mason.nvim",
                        "mason-org/mason-lspconfig.nvim",
                        "WhoIsSethDaniel/mason-tool-installer.nvim",
                        { "j-hui/fidget.nvim", opts = {} },
                        "saghen/blink.cmp",
                },
                config = function()
                        vim.api.nvim_create_autocmd("LspAttach", {
                                group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
                                callback = function(event)
                                        local map = function(keys, func, desc, mode)
                                                mode = mode or "n"
                                                vim.keymap.set(
                                                        mode,
                                                        keys,
                                                        func,
                                                        { buffer = event.buf, desc = "LSP: " .. desc }
                                                )
                                        end

                                        map("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
                                        map("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction", { "n", "x" })
                                        map("<leader>cd", vim.lsp.buf.hover, "[C]ode [D]ocumentation", { "n", "x" })
                                        map("gr", function()
                                                Snacks.picker.lsp_references()
                                        end, "[G]oto [R]eferences")
                                        map("gI", function()
                                                Snacks.picker.lsp_implementations()
                                        end, "[G]oto [I]mplementation")
                                        map("gd", function()
                                                Snacks.picker.lsp_definitions()
                                        end, "[G]oto [D]efinition")
                                        map("gD", function()
                                                Snacks.picker.lsp_declarations()
                                        end, "[G]oto [D]eclaration")
                                        map("<leader>ds", function()
                                                Snacks.picker.lsp_symbols()
                                        end, "Open [D]ocument [S]ymbols")
                                        map("<leader>ws", function()
                                                Snacks.picker.lsp_workspace_symbols()
                                        end, "Open [W]orkspace [S]ymbols")
                                        map("gt", function()
                                                Snacks.picker.lsp_type_definitions()
                                        end, "[G]oto [T]ype Definition")

                                        local client = vim.lsp.get_client_by_id(event.data.client_id)

                                        -- Highlight references of the word under the cursor while it rests there.
                                        if
                                                client
                                                and client:supports_method("textDocument/documentHighlight", event.buf)
                                        then
                                                local highlight_augroup =
                                                        vim.api.nvim_create_augroup("lsp-highlight", { clear = false })
                                                vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
                                                        buffer = event.buf,
                                                        group = highlight_augroup,
                                                        callback = vim.lsp.buf.document_highlight,
                                                })
                                                vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
                                                        buffer = event.buf,
                                                        group = highlight_augroup,
                                                        callback = vim.lsp.buf.clear_references,
                                                })
                                                vim.api.nvim_create_autocmd("LspDetach", {
                                                        group = vim.api.nvim_create_augroup(
                                                                "lsp-detach",
                                                                { clear = true }
                                                        ),
                                                        callback = function(event2)
                                                                vim.lsp.buf.clear_references()
                                                                vim.api.nvim_clear_autocmds({
                                                                        group = "lsp-highlight",
                                                                        buffer = event2.buf,
                                                                })
                                                        end,
                                                })
                                        end

                                        if client and client:supports_method("textDocument/inlayHint", event.buf) then
                                                map("<leader>th", function()
                                                        vim.lsp.inlay_hint.enable(
                                                                not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
                                                        )
                                                end, "[T]oggle Inlay [H]ints")
                                        end
                                end,
                        })

                        vim.diagnostic.config({
                                severity_sort = true,
                                float = { border = "rounded", source = "if_many" },
                                signs = vim.g.have_nerd_font
                                                and {
                                                        text = {
                                                                [vim.diagnostic.severity.ERROR] = "󰅚 ",
                                                                [vim.diagnostic.severity.WARN] = "󰀪 ",
                                                                [vim.diagnostic.severity.INFO] = "󰋽 ",
                                                                [vim.diagnostic.severity.HINT] = "󰌶 ",
                                                        },
                                                }
                                        or {},
                                virtual_text = { source = "if_many", spacing = 2 },
                        })

                        local capabilities = require("blink.cmp").get_lsp_capabilities()

                        -- Flags for files without a compile_commands.json/compile_flags.txt:
                        -- OpenMP (omp.h ships with clangd) and the MS-MPI SDK headers.
                        local clangd_fallback_flags = { "-fopenmp" }
                        if vim.env.MSMPI_INC and vim.uv.fs_stat(vim.env.MSMPI_INC) then
                                local inc = vim.fs.normalize(vim.env.MSMPI_INC)
                                vim.list_extend(clangd_fallback_flags, { "-I" .. inc, "-I" .. inc .. "/x64" })
                        end

                        -- jdtls (java.lua) and roslyn (roslyn-nvim.lua) are started by their own plugins.
                        local servers = {
                                biome = {},
                                clangd = {
                                        init_options = { fallbackFlags = clangd_fallback_flags },
                                },
                                rust_analyzer = {
                                        settings = {
                                                ["rust-analyzer"] = {
                                                        cargo = {
                                                                allFeatures = true,
                                                                loadOutDirsFromCheck = true,
                                                                runBuildScripts = true,
                                                                buildScripts = { enable = true },
                                                        },
                                                        procMacro = {
                                                                enable = true,
                                                                ignored = {
                                                                        ["async-trait"] = { "async_trait" },
                                                                        ["napi-derive"] = { "napi" },
                                                                        ["async-recursion"] = { "async_recursion" },
                                                                },
                                                        },
                                                        checkOnSave = true,
                                                        check = {
                                                                command = "clippy",
                                                                extraArgs = { "--no-deps" },
                                                                allFeatures = true,
                                                        },
                                                        completion = {
                                                                callable = { snippets = "fill_arguments" },
                                                                fullFunctionSignatures = { enable = true },
                                                                autoimport = { enable = true },
                                                                postfix = { enable = true },
                                                                privateEditable = { enable = true },
                                                        },
                                                        imports = {
                                                                granularity = { group = "module", enforce = true },
                                                                prefix = "self",
                                                        },
                                                        inlayHints = {
                                                                chainingHints = { enable = true },
                                                                parameterHints = { enable = true },
                                                                typeHints = { enable = true },
                                                                closingBraceHints = { enable = true, minLines = 25 },
                                                        },
                                                        diagnostics = {
                                                                enable = true,
                                                                experimental = { enable = true },
                                                        },
                                                        files = {
                                                                excludeDirs = {
                                                                        ".direnv",
                                                                        ".git",
                                                                        "target",
                                                                        "node_modules",
                                                                },
                                                        },
                                                },
                                        },
                                },
                                intelephense = {},
                                lua_ls = {
                                        settings = {
                                                Lua = {
                                                        completion = { callSnippet = "Replace" },
                                                },
                                        },
                                },
                        }

                        for name, config in pairs(servers) do
                                config.capabilities =
                                        vim.tbl_deep_extend("force", {}, capabilities, config.capabilities or {})
                                vim.lsp.config(name, config)
                        end

                        local ensure_installed = vim.tbl_keys(servers)
                        vim.list_extend(ensure_installed, { "stylua" })
                        require("mason-tool-installer").setup({ ensure_installed = ensure_installed })

                        -- Installs go through mason-tool-installer above; this only enables the servers.
                        require("mason-lspconfig").setup({
                                ensure_installed = {},
                                automatic_installation = false,
                        })
                end,
        },
}
