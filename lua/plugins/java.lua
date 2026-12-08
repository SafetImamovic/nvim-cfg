-- Java (Minecraft modding): jdtls via nvim-jdtls, debugging via nvim-dap.
-- jdtls is deliberately NOT in nvim-lsp.lua's `servers`: nvim-jdtls starts it per project instead.
--
-- Debug Minecraft: run `./gradlew :fabric:runClient --debug-jvm` (or :neoforge:runClient),
-- then <leader>dc and pick "Attach to Minecraft (5005)".

local jdk25 = "C:/Program Files/Java/jdk-25"
local jdk21 = "C:/Program Files/Java/jdk-21" -- for 1.21.x backports

local mason_packages = { "jdtls", "java-debug-adapter", "java-test" }

---Eclipse formatter settings for jdtls: a project-local eclipse-formatter.xml at the
---repo root wins, otherwise the style shipped with this config (8-space indent, Allman braces).
---@param root string
---@return table
local function format_settings(root)
        for _, name in ipairs({ "eclipse-formatter.xml", ".eclipse-formatter.xml" }) do
                local path = root .. "/" .. name
                if vim.uv.fs_stat(path) then
                        -- Unknown profile name: let jdtls use the file's first profile.
                        return { url = vim.uri_from_fname(path) }
                end
        end
        return {
                url = vim.uri_from_fname(vim.fn.stdpath("config") .. "/formatters/eclipse-java.xml"),
                profile = "Allman8",
        }
end

---Debug + test adapter jars jdtls loads as extensions.
---@return string[]
local function jdtls_bundles()
        local root = vim.fn.stdpath("data") .. "/mason/packages"
        local bundles = vim.fn.glob(
                root .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
                true,
                true
        )
        for _, jar in ipairs(vim.fn.glob(root .. "/java-test/extension/server/*.jar", true, true)) do
                -- These two break jdtls when loaded as bundles.
                if not jar:match("runner%-jar%-with%-dependencies") and not jar:match("jacocoagent") then
                        table.insert(bundles, jar)
                end
        end
        return bundles
end

local function start_jdtls()
        -- Gradle wrapper first so multi-project builds (common/fabric/neoforge) resolve to the repo root.
        local root = vim.fs.root(0, { "gradlew", "settings.gradle", "settings.gradle.kts", ".git" })
        if not root then
                return
        end

        local jdtls = require("jdtls")
        -- One workspace per project; jdtls keeps its index here (wipe with :JdtWipeDataAndRestart).
        local workspace = vim.fn.stdpath("data") .. "/jdtls-workspace/" .. vim.fn.fnamemodify(root, ":t")

        jdtls.start_or_attach({
                -- Minecraft projects are big: give the server memory.
                cmd = { "jdtls", "-data", workspace, "--jvm-arg=-Xmx4g" },
                cmd_env = { JAVA_HOME = jdk25 },
                root_dir = root,
                capabilities = require("blink.cmp").get_lsp_capabilities(),
                settings = {
                        java = {
                                configuration = {
                                        updateBuildConfiguration = "interactive",
                                        runtimes = {
                                                { name = "JavaSE-25", path = jdk25, default = true },
                                                { name = "JavaSE-21", path = jdk21 },
                                        },
                                },
                                import = {
                                        gradle = {
                                                enabled = true,
                                                wrapper = { enabled = true },
                                                java = { home = jdk25 },
                                        },
                                },
                                eclipse = { downloadSources = true },
                                maven = { downloadSources = true },
                                contentProvider = { preferred = "fernflower" },
                                signatureHelp = { enabled = true },
                                inlayHints = { parameterNames = { enabled = "literals" } },
                                completion = {
                                        favoriteStaticMembers = {
                                                "org.junit.jupiter.api.Assertions.*",
                                        },
                                },
                                sources = { organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 } },
                                -- conform falls back to jdtls for Java, so this profile drives format-on-save.
                                format = { enabled = true, settings = format_settings(root) },
                        },
                },
                init_options = { bundles = jdtls_bundles() },
                on_attach = function(_, bufnr)
                        jdtls.setup_dap({ hotcodereplace = "auto" })
                        local map = function(keys, func, desc)
                                vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "Java: " .. desc })
                        end
                        map("<leader>jo", jdtls.organize_imports, "[O]rganize imports")
                        map("<leader>jv", jdtls.extract_variable, "Extract [V]ariable")
                        map("<leader>jm", jdtls.extract_method, "Extract [M]ethod")
                        map("<leader>jt", jdtls.test_nearest_method, "[T]est nearest method")
                        map("<leader>jT", jdtls.test_class, "[T]est class")
                end,
        })
end

return {
        {
                "mfussenegger/nvim-jdtls",
                ft = "java",
                dependencies = { "mason-org/mason.nvim", "mfussenegger/nvim-dap", "saghen/blink.cmp" },
                config = function()
                        -- Install the Java tools through Mason on first use.
                        local registry = require("mason-registry")
                        registry.refresh(function()
                                for _, name in ipairs(mason_packages) do
                                        local ok, pkg = pcall(registry.get_package, name)
                                        if ok and not pkg:is_installed() then
                                                pkg:install()
                                        end
                                end
                        end)

                        vim.api.nvim_create_autocmd("FileType", {
                                group = vim.api.nvim_create_augroup("java-jdtls", { clear = true }),
                                pattern = "java",
                                callback = start_jdtls,
                        })
                        -- The buffer that triggered lazy-loading already fired its FileType event.
                        start_jdtls()
                end,
        },
        {
                "mfussenegger/nvim-dap",
                lazy = true,
                dependencies = {
                        { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
                },
                keys = {
                        {
                                "<leader>dc",
                                function()
                                        require("dap").continue()
                                end,
                                desc = "[D]ebug: Start/[C]ontinue",
                        },
                        {
                                "<leader>db",
                                function()
                                        require("dap").toggle_breakpoint()
                                end,
                                desc = "[D]ebug: Toggle [B]reakpoint",
                        },
                        {
                                "<leader>do",
                                function()
                                        require("dap").step_over()
                                end,
                                desc = "[D]ebug: Step [O]ver",
                        },
                        {
                                "<leader>di",
                                function()
                                        require("dap").step_into()
                                end,
                                desc = "[D]ebug: Step [I]nto",
                        },
                        {
                                "<leader>dO",
                                function()
                                        require("dap").step_out()
                                end,
                                desc = "[D]ebug: Step [O]ut",
                        },
                        {
                                "<leader>dq",
                                function()
                                        require("dap").terminate()
                                end,
                                desc = "[D]ebug: [Q]uit",
                        },
                        {
                                "<leader>du",
                                function()
                                        require("dapui").toggle()
                                end,
                                desc = "[D]ebug: Toggle [U]I",
                        },
                },
                config = function()
                        local dap, dapui = require("dap"), require("dapui")
                        dapui.setup()
                        dap.listeners.after.event_initialized["dapui"] = dapui.open
                        dap.listeners.before.event_terminated["dapui"] = dapui.close
                        dap.listeners.before.event_exited["dapui"] = dapui.close

                        -- Minecraft dev clients/servers started with `--debug-jvm` listen on 5005.
                        dap.configurations.java = {
                                {
                                        type = "java",
                                        request = "attach",
                                        name = "Attach to Minecraft (5005)",
                                        hostName = "127.0.0.1",
                                        port = 5005,
                                },
                        }
                end,
        },
}
