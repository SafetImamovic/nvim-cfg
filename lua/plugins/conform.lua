local exe_suffix = vim.fn.has("win32") == 1 and ".exe" or ""

---Absolute path to the rustup-managed rustfmt shim, or nil.
---@return string?
local function rustup_rustfmt()
	local cargo_home = vim.env.CARGO_HOME or (vim.env.HOME or vim.env.USERPROFILE) .. "/.cargo"
	local exe = vim.fs.normalize(cargo_home .. "/bin/rustfmt") .. exe_suffix
	return vim.uv.fs_stat(exe) and exe or nil
end

---Whether a nightly toolchain with rustfmt is installed. Result is cached
---because this runs on every format.
local has_nightly_rustfmt = (function()
	local cached
	return function()
		if cached == nil then
			local rustup_home = vim.env.RUSTUP_HOME or ((vim.env.HOME or vim.env.USERPROFILE) .. "/.rustup")
			cached = #vim.fn.glob(
				vim.fs.normalize(rustup_home) .. "/toolchains/nightly-*/bin/rustfmt" .. exe_suffix,
				true,
				true
			) > 0
		end
		return cached
	end
end)()

return {
	-- Autoformat
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			"<leader>lf",
			function()
				require("conform").format({ async = true, lsp_format = "fallback" })
			end,
			mode = "",
			desc = "[F]ormat buffer",
		},
	},
	opts = {
		-- Was false, which hid formatter failures entirely -- a formatter that
		-- errors or no-ops just looks like "formatting doesn't work".
		notify_on_error = true,
		formatters_by_ft = {
			lua = { "stylua" },
			luau = { "stylua" },
			python = { "black" },
			bib = { "bibtex-tidy" },
			rust = { "rustfmt" },
			markdown = { "prettier" },
			javascript = { "biome" },
			typescript = { "biome" },
			javascriptreact = { "biome" },
			typescriptreact = { "biome" },
			json = { "biome" },
			c = { "clang-format" },
			cpp = { "clang-format" },
		},

		formatters = {
			rustfmt = {
				-- Mason ships rustfmt 1.5.1-nightly (2022) and its shim shadows the
				-- rustup toolchain on PATH. That build cannot parse modern syntax
				-- (let-chains, edition 2024) and echoes the input back *unchanged
				-- with exit code 0*, so formatting silently does nothing. Always
				-- prefer the toolchain rustfmt, which tracks the installed rustc.
				command = function()
					return rustup_rustfmt() or "rustfmt"
				end,

				-- Same idea as clang-format below: a project-local rustfmt.toml
				-- wins, otherwise fall back to the style shipped with this config.
				-- rustfmt has no `--style=file:<path>`, so the file is passed with
				-- `--config-path`. Without it rustfmt only searches upward from its
				-- cwd and never sees the config directory.
				args = function(self, ctx)
					local args = { "--emit=stdout" }

					-- Most options in formatters/.rustfmt.toml (brace_style,
					-- indent_style, struct_lit_single_line, wrap_comments, ...) are
					-- unstable, so stable rustfmt drops them with a warning. Use the
					-- nightly toolchain when it is installed; fall back silently to
					-- whatever `command` resolved when it is not.
					-- `+nightly` is understood by the rustup shim only.
					if rustup_rustfmt() and has_nightly_rustfmt() then
						table.insert(args, 1, "+nightly")
					end

					local edition = require("conform.util").parse_rust_edition(ctx.dirname)
						or (self.options and self.options.default_edition)
						or "2021"
					table.insert(args, "--edition=" .. edition)

					local local_cfg =
						vim.fs.find({ "rustfmt.toml", ".rustfmt.toml" }, { path = ctx.dirname, upward = true })[1]
					table.insert(
						args,
						"--config-path=" .. (local_cfg or (vim.fn.stdpath("config") .. "/formatters/.rustfmt.toml"))
					)

					return args
				end,
			},

			biome = {
				-- Same fallback as clang-format: a project-local biome.json wins,
				-- otherwise the style shipped with this config.
				args = function(_, ctx)
					local args = { "format", "--stdin-file-path", "$FILENAME" }
					local local_cfg =
						vim.fs.find({ "biome.json", "biome.jsonc" }, { path = ctx.dirname, upward = true })[1]
					if not local_cfg then
						table.insert(args, 2, "--config-path=" .. vim.fn.stdpath("config") .. "/formatters")
					end
					return args
				end,
			},

			["clang-format"] = {
				-- Use a project-local .clang-format when one exists, otherwise fall
				-- back to the style shipped with this config.
				args = function(_, ctx)
					local local_style = vim.fs.find(".clang-format", { path = ctx.dirname, upward = true })[1]
					local style = local_style and "file"
						or ("file:" .. vim.fn.stdpath("config") .. "/formatters/.clang-format")
					return { "--style=" .. style, "-assume-filename", "$FILENAME" }
				end,
			},
		},

		format_on_save = {
			timeout_ms = 1000,
			lsp_format = "fallback",
		},
	},
}
