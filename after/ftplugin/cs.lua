-- C#: 8-space indentation, Allman braces.
-- Brace placement on format comes from ~/.editorconfig (read by roslyn.nvim).
vim.opt_local.expandtab = true
vim.opt_local.tabstop = 8
vim.opt_local.shiftwidth = 8
vim.opt_local.softtabstop = 8
vim.opt_local.cindent = true
vim.opt_local.cinoptions = "{0,}0"

-- `sout` + space -> Console.WriteLine(|); with the trigger space swallowed.
vim.cmd([[
function! CsEatSpace() abort
        let c = nr2char(getchar(0))
        return c =~# '\s' ? '' : c
endfunction
iabbrev <buffer> sout Console.WriteLine();<Left><Left><C-R>=CsEatSpace()<CR>
]])
