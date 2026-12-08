-- :ProjectInit copies the editorconfig and formatter configs in formatters/ into
-- the current project's root. Files matching the project type are preselected
-- in a multi-select picker (<Tab> toggles, <CR> copies the selection).

local source_dir = vim.fn.stdpath("config") .. "/formatters"

local root_markers = {
        ".git",
        "Cargo.toml",
        "gradlew",
        "settings.gradle",
        "settings.gradle.kts",
        "pom.xml",
        "package.json",
        "CMakeLists.txt",
        "meson.build",
        "Makefile",
}

---@param root string
---@param names string[]
---@return boolean
local function has_any(root, names)
        for _, name in ipairs(names) do
                if #vim.fn.glob(root .. "/" .. name, true, true) > 0 then
                        return true
                end
        end
        return false
end

---Per source file: the name it gets in the project, and whether it fits the project.
---Files in formatters/ without an entry are still listed, just not preselected.
---@type table<string, { dest?: string, detect: fun(root: string): boolean }>
local presets = {
        [".editorconfig"] = {
                detect = function()
                        return true
                end,
        },
        [".rustfmt.toml"] = {
                detect = function(root)
                        return has_any(root, { "Cargo.toml" })
                end,
        },
        [".clang-format"] = {
                detect = function(root)
                        return has_any(
                                root,
                                { "CMakeLists.txt", "meson.build", "Makefile", "*.c", "*.h", "*.cpp", "*.hpp" }
                        )
                end,
        },
        -- java.lua picks up eclipse-formatter.xml at the project root.
        ["eclipse-java.xml"] = {
                dest = "eclipse-formatter.xml",
                detect = function(root)
                        return has_any(root, { "gradlew", "build.gradle", "build.gradle.kts", "pom.xml" })
                end,
        },
        ["biome.json"] = {
                detect = function(root)
                        return has_any(root, { "package.json" })
                end,
        },
}

---@return string
local function project_root()
        return vim.fs.root(0, root_markers) or vim.fs.root(vim.fn.getcwd(), root_markers) or vim.fn.getcwd()
end

---Copy each item into root, asking before overwriting an existing file.
---@param root string
---@param items { src: string, dest: string }[]
local function copy_files(root, items)
        local copied, skipped = {}, {}
        local overwrite_all = false

        for _, item in ipairs(items) do
                local target = root .. "/" .. item.dest
                local write = true

                if vim.uv.fs_stat(target) and not overwrite_all then
                        local choice = vim.fn.confirm(
                                item.dest .. " already exists. Overwrite?",
                                "&Yes\n&No\n&All\n&Cancel",
                                2
                        )
                        if choice == 3 then
                                overwrite_all = true
                        elseif choice == 4 or choice == 0 then
                                break
                        elseif choice ~= 1 then
                                write = false
                        end
                end

                if write then
                        local ok, err = vim.uv.fs_copyfile(item.src, target)
                        if ok then
                                table.insert(copied, item.dest)
                        else
                                vim.notify("ProjectInit: " .. item.dest .. ": " .. err, vim.log.levels.ERROR)
                        end
                else
                        table.insert(skipped, item.dest)
                end
        end

        local msg = ("Copied to %s: %s"):format(root, #copied > 0 and table.concat(copied, ", ") or "nothing")
        if #skipped > 0 then
                msg = msg .. "\nSkipped: " .. table.concat(skipped, ", ")
        end
        vim.notify(msg, vim.log.levels.INFO, { title = "ProjectInit" })
end

local function project_init()
        local root = project_root()
        local items, preselected = {}, {}

        for name, kind in vim.fs.dir(source_dir) do
                if kind == "file" then
                        local preset = presets[name]
                        local dest = preset and preset.dest or name
                        local item = {
                                text = dest,
                                file = source_dir .. "/" .. name,
                                src = source_dir .. "/" .. name,
                                dest = dest,
                        }
                        table.insert(items, item)
                        if preset and preset.detect(root) then
                                table.insert(preselected, item)
                        end
                end
        end
        table.sort(items, function(a, b)
                return a.dest < b.dest
        end)

        Snacks.picker.pick({
                title = "Project Init → " .. root,
                items = items,
                format = "file",
                preview = "file",
                on_show = function(picker)
                        picker.list:set_selected(preselected)
                end,
                confirm = function(picker)
                        local selected = picker:selected({ fallback = true })
                        picker:close()
                        vim.schedule(function()
                                copy_files(root, selected)
                        end)
                end,
        })
end

vim.api.nvim_create_user_command("ProjectInit", project_init, {
        desc = "Copy editorconfig/formatter configs into the project root",
})
vim.keymap.set("n", "<leader>pi", project_init, { desc = "[P]roject [I]nit formatter configs" })
