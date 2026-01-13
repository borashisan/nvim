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
  use 'Exafunction/windsurf.vim'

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

-- coc.nvim 設定
-- noremap <C-t> <C-o>
vim.keymap.set('n', '<C-t>', '<C-o>', { noremap = true })

-- nmap <silent> <C-]> <Plug>(coc-definition)
-- <Plug> を使用する場合は remap = true が必要です
vim.keymap.set('n', '<C-]>', '<Plug>(coc-definition)', { silent = true, remap = true })

-- nmap <silent> gr <Plug>(coc-references)
vim.keymap.set('n', 'gr', '<Plug>(coc-references)', { silent = true, remap = true })


-- vim-airline 設定
-- let g:airline#extensions#tabline#enabled = 1
-- 変数名に '#' が含まれる場合はブラケット記法を使います
vim.g['airline#extensions#tabline#enabled'] = 1

-- タブ切り替え設定 (Shift + 矢印)
-- nmap <S-Left> <Plug>AirlineSelectPrevTab
vim.keymap.set('n', '<S-Left>', '<Plug>AirlineSelectPrevTab', { remap = true })

-- nmap <S-Right> <Plug>AirlineSelectNextTab
vim.keymap.set('n', '<S-Right>', '<Plug>AirlineSelectNextTab', { remap = true })

-- codeium
vim.g.codeium_enabled = false

-- fzf.vim の設定

---- 1. Git管理下なら :GFiles、そうでなければ :Files を実行する関数
--local function fzf_omni_files()
--  -- git rev-parse は git status より軽量で、リポジトリ内かどうかの判定に適しています
--  vim.fn.system('git rev-parse --is-inside-work-tree')
--
--  if vim.v.shell_error == 0 then
--    vim.cmd('GFiles')
--  else
--    vim.cmd('Files')
--  end
--end

-- 2. キーマッピングの登録
-- vim.keymap.set({モード}, {キー}, {実行内容}, {オプション})
local opts = { noremap = true, silent = true }

-- Ctrl + p で Git判定付きファイル検索
vim.keymap.set('n', '<C-p>', ':Files<CR>', opts)

-- Ctrl + e で 履歴表示
vim.keymap.set('n', '<C-e>', ':History<CR>', opts)

-- 1. カスタム Rg コマンドの定義
vim.api.nvim_create_user_command('Rg', function(opts)
  -- 実行するリサーチコマンドのベース
  local command_fmt = 'rg --column --line-number --hidden --ignore-case --no-heading --color=always %s'
  local initial_command = string.format(command_fmt, vim.fn.shellescape(opts.args))

  -- プレビュー設定の構築
  local preview_args
  if opts.bang then
    -- :Rg! の場合（画面上部に60%でプレビュー表示）
    preview_args = vim.fn['fzf#vim#with_preview']({ options = '--delimiter : --nth 3..' }, 'up:60%')
  else
    -- :Rg の場合（右側に50%でプレビュー、初期状態は非表示、'?' でトグル）
    preview_args = vim.fn['fzf#vim#with_preview']({ options = '--exact --delimiter : --nth 3..' }, 'right:50%:hidden', '?')
  end

  -- fzf#vim#grep を呼び出し
  vim.fn['fzf#vim#grep'](initial_command, 1, preview_args, opts.bang)
end, { bang = true, nargs = '*' })

-- 2. キーマッピング (Ctrl + g)
vim.keymap.set('n', '<C-g>', ':Rg<CR>', { noremap = true, silent = true })
