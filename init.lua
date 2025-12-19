---------------------------------------------------------
-- 基本オプション再現 (init.vim の引き継ぎ)
---------------------------------------------------------
local opt = vim.opt
local g   = vim.g
local map = vim.keymap.set

-- 表示
opt.number = true

-- バックアップ系
opt.backup = false
opt.swapfile = false

-- エンコーディング
opt.encoding = "utf-8"

-- クリップボード共有
opt.clipboard = ""
opt.clipboard:append({ "unnamed", "unnamedplus" })

-- インデント（タブをスペース2に）
opt.expandtab = true       -- タブをスペースに変換
opt.tabstop = 2            -- タブ幅
opt.shiftwidth = 2         -- 自動インデント時のスペース数

-- バックスペース
opt.backspace = { "indent", "eol", "start" }

-- 入力モードのカーソル形状
vim.cmd([[
  let &t_SI = "\e[6 q"
  let &t_EI = "\e[1 q"
]])

-- キー入力遅延
opt.ttimeout = true
opt.ttimeoutlen = 1
opt.ttyfast = true

-- ; を : に
map({ "n", "x", "o" }, ";", ":", { noremap = true, nowait = true })

---------------------------------------------------------
-- プラグイン: packer
---------------------------------------------------------
local ensure_packer = function()
  local fn = vim.fn
  local install_path = fn.stdpath("data") .. "/site/pack/packer/start/packer.nvim"
  if fn.empty(fn.glob(install_path)) > 0 then
    fn.system({
      "git",
      "clone",
      "--depth",
      "1",
      "https://github.com/wbthomason/packer.nvim",
      install_path,
    })
    vim.cmd([[packadd packer.nvim]])
    return true
  end
  return false
end

local packer_bootstrap = ensure_packer()

require("packer").startup(function(use)
  use "wbthomason/packer.nvim"

  use { "neoclide/coc.nvim", branch = "release" }
  use "lambdalisue/fern.vim"
  use "lambdalisue/fern-hijack.vim"
  use "lambdalisue/fern-git-status.vim"
  use "vim-airline/vim-airline"
  use "vim-airline/vim-airline-themes"
  use "airblade/vim-gitgutter"
  use { "junegunn/fzf", run = function() vim.fn["fzf#install"]() end }
  use "junegunn/fzf.vim"
  use "kassio/neoterm"
  use "cohama/lexima.vim"
  use "doums/darcula"
  use "APZelos/blamer.nvim"
  use "bronson/vim-trailing-whitespace"
  use { "maxmellon/vim-jsx-pretty", ft = { "javascript", "javascript.jsx" } }
  use "yuezk/vim-js"
  use "mattn/emmet-vim"

  use {
    "zbirenbaum/copilot.lua",
    event = "InsertEnter",
    cmd = "Copilot",
    requires = {
      "copilotlsp-nvim/copilot-lsp",
    },
    config = function()
      vim.g.copilot_nes_debounce = 500

      require("copilot").setup({
        suggestion = {
          enabled = true,
          auto_trigger = true,
          keymap = {
            accept = false,       -- ★ 組み込みの accept キーを無効化
            accept_word = false,
            accept_line  = false,
            next   = false,
            prev   = false,
            dismiss = "<C-]>",    -- ここはお好み
          },
        },
        panel = {
          enabled = true,
        },
        nes = {
          enabled = true,
          auto_trigger = true,
          keymap = {
            -- NES 用のキーは一旦デフォルトのまま or 好きなキーに
            accept_and_goto = false,
            accept = false,
            dismiss = "<Esc>",
          },
        },
      })

      require("copilot-lsp").setup({
        nes = {
          move_count_threshold = 3,
        },
      })
    end,
  }

  -- Insertモード: NES があれば NES、なければ Copilot ゴースト、それもなければ普通の Tab
  vim.keymap.set("i", "<Tab>", function()
    local bufnr = vim.api.nvim_get_current_buf()

    -- ① NES 優先
    local ok_nes, nes = pcall(require, "copilot-lsp.nes")
    if ok_nes and vim.b[bufnr].nes_state then
      -- README系でよく見る「先頭にジャンプ or 適用＋末尾へ」のパターン
      local _ = nes.walk_cursor_start_edit()
        or (nes.apply_pending_nes() and nes.walk_cursor_end_edit())
      return
    end

    -- ② インライン suggestion（ゴーストテキスト）
    local ok_suggest, suggestion = pcall(require, "copilot.suggestion")
    if ok_suggest and suggestion.is_visible() then
      suggestion.accept()
      return
    end

    -- ③ それ以外は普通の Tab
    vim.api.nvim_feedkeys(
      vim.api.nvim_replace_termcodes("<Tab>", true, false, true),
      "n",
      false
    )
  end, { silent = true })

  -- Normalモード: NES があれば Tab で操作、なければ <C-i> 相当でフォールバック
  vim.keymap.set("n", "<Tab>", function()
    local bufnr = vim.api.nvim_get_current_buf()
    local ok_nes, nes = pcall(require, "copilot-lsp.nes")

    if ok_nes and vim.b[bufnr].nes_state then
      local _ = nes.walk_cursor_start_edit()
        or (nes.apply_pending_nes() and nes.walk_cursor_end_edit())
      return nil
    end

    -- NES がないときは <C-i> として扱う（NES のドキュメントでもよくあるパターン）
    return vim.api.nvim_replace_termcodes("<C-i>", true, false, true)
  end, { expr = true, desc = "Accept Copilot NES suggestion or jump" })

  if packer_bootstrap then
    require("packer").sync()
  end
end)

---------------------------------------------------------
-- Vimscript で書いた方がラクな設定（lexima など）
---------------------------------------------------------
vim.cmd([[
syntax enable

" Rg コマンド（fzf）
command! -bang -nargs=* Rg
  \ call fzf#vim#grep(
  \ 'rg --column --line-number --hidden --ignore-case --no-heading --color=always '.shellescape(<q-args>), 1,
  \ <bang>0 ? fzf#vim#with_preview({'options': '--delimiter : --nth 3..'}, 'up:60%')
  \ : fzf#vim#with_preview({'options': '--exact --delimiter : --nth 3..'}, 'right:50%:hidden', '?'),
  \ <bang>0)

" coc と lexima の Enter キーまわり
let g:lexima_no_default_rules = 1
call lexima#set_default_rules()
call lexima#insmode#map_hook('before', '<CR>', '')

inoremap <silent><expr> <CR> coc#pum#visible() ? coc#pum#confirm() :
      \ "\<C-g>u\<C-r>=lexima#expand('<LT>CR>', 'i')\<CR><C-r>=coc#on_enter()\<CR>"

" 透過背景
augroup TransparentBG
  autocmd!
  autocmd Colorscheme * highlight Normal ctermbg=none
  autocmd Colorscheme * highlight NonText ctermbg=none
  autocmd Colorscheme * highlight LineNr ctermbg=none
  autocmd Colorscheme * highlight Folded ctermbg=none
  autocmd Colorscheme * highlight EndOfBuffer ctermbg=none
augroup END
]])

---------------------------------------------------------
-- colorscheme
---------------------------------------------------------
vim.cmd("colorscheme darcula")

-- neoterm
-- キーマッピング (Shift + T でトグル)
vim.keymap.set('n', '<S-T>', ':Ttoggle<CR>', { silent = true })

-- 設定値 (グローバル変数)
vim.g.neoterm_default_mod = 'belowright'
vim.g.neoterm_size = 20
vim.g.neoterm_autoinsert = 1

-- fern
-- 隠しファイルを表示しない (1 = default hidden)
-- ※ 変数名に # が含まれる場合は vim.g["..."] の形式を使います
vim.g["fern#default_hidden"] = 1

-- Ctrl + n でトグル表示
-- :Fern . -reveal=% (現在のファイルを選択状態にする) -drawer (ドロワーモード) -width=40
vim.keymap.set("n", "<C-n>", ":Fern . -reveal=% -drawer -toggle -width=40<CR>", { silent = true })
