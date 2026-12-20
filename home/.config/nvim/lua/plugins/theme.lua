return {
  {
    'rose-pine/neovim',
    name = 'rose-pine',
    priority = 1000,  -- load before other plugins so highlights are set first
    lazy = false,
    config = function()
      require('rose-pine').setup({
        variant = 'moon',       -- match Ghostty's rose-pine-moon
        styles = {
          transparency = true,  -- let Ghostty's blurred background show through
        },
      })
      vim.cmd.colorscheme('rose-pine-moon')
    end,
  },
}
