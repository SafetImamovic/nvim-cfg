-- Java: 8-space indentation, Allman braces.
-- Brace placement on format comes from formatters/eclipse-java.xml (passed to jdtls in lua/plugins/java.lua).
vim.opt_local.expandtab = true
vim.opt_local.tabstop = 8
vim.opt_local.shiftwidth = 8
vim.opt_local.softtabstop = 8
vim.opt_local.cindent = true
vim.opt_local.cinoptions = "{0,}0"
