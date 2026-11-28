-- Configurazione LSP (tinymist) e anteprima live (typst-preview.nvim) per Typst

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
})

vim.lsp.config('tinymist', {
  cmd = { 'tinymist' },
  filetypes = { 'typst' },
  root_markers = { 'typst.toml', '.git' },
  settings = {
    exportPdf = 'onSave',
    formatterMode = 'typstyle',
    semanticTokens = 'disable',
  },
})
vim.lsp.enable('tinymist')

local open_preview_script = vim.fn.expand('~/.config/nvim/scripts/open-typst-preview.sh')

local ok, typst_preview = pcall(require, 'typst-preview')
if ok then
  typst_preview.setup({
    open_cmd = vim.fn.shellescape(open_preview_script) .. ' %s',
    dependencies_bin = {
      ['tinymist'] = 'tinymist',
      ['websocat'] = 'websocat',
    },
    follow_cursor = true,
    get_root = function(path_of_main_file)
      local root = os.getenv('TYPST_ROOT')
      if root then
        return root
      end
      local main_dir = vim.fs.dirname(vim.fn.fnamemodify(path_of_main_file, ':p'))
      local found = vim.fs.find({ 'typst.toml' }, { path = main_dir, upward = true })
      if #found > 0 then
        return vim.fs.dirname(found[1])
      end
      return main_dir
    end,
  })
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'typst',
  callback = function(event)
    local opts = { buffer = event.buf, silent = true }
    vim.keymap.set('n', '<leader>tp', '<cmd>TypstPreviewToggle<cr>',
      vim.tbl_extend('force', opts, { desc = 'Typst: Toggle live preview' }))
    vim.keymap.set('n', '<leader>tc', '<cmd>TypstPreviewSyncCursor<cr>',
      vim.tbl_extend('force', opts, { desc = 'Typst: Sync preview to cursor' }))
    vim.keymap.set('n', '<leader>tf', '<cmd>TypstPreviewFollowCursorToggle<cr>',
      vim.tbl_extend('force', opts, { desc = 'Typst: Toggle follow cursor' }))
    vim.keymap.set('n', '<leader>td', vim.diagnostic.setloclist,
      vim.tbl_extend('force', opts, { desc = 'Typst: Open diagnostics list' }))

    if #vim.api.nvim_list_uis() > 0
      and not vim.b[event.buf].typst_preview_auto_started
      and vim.api.nvim_buf_get_name(event.buf) ~= ''
    then
      vim.b[event.buf].typst_preview_auto_started = true
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(event.buf) and vim.api.nvim_get_current_buf() == event.buf then
          pcall(vim.cmd, 'TypstPreview')
        end
      end)
    end
  end,
})
