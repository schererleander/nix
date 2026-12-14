{
  flake.modules.homeManager.neovim =
    { pkgs, ... }:
    {
      programs.neovim = {
        defaultEditor = true;
        enable = true;
        extraPackages = with pkgs; [
          tree-sitter
          git
          ripgrep
          fd
          gcc
        ];

        plugins = with pkgs.vimPlugins; [
          gruvbox-nvim
          mini-starter
          gitsigns-nvim
          nvim-autopairs
          telescope-nvim
          fidget-nvim
          plenary-nvim
          (nvim-treesitter.withPlugins (parsers: [
            parsers.bash
            parsers.c
            parsers.cpp
            parsers.css
            parsers.go
            parsers.html
            parsers.javascript
            parsers.json
            parsers.latex
            parsers.lua
            parsers.markdown
            parsers.markdown_inline
            parsers.nix
            parsers.python
            parsers.regex
            parsers.rust
            parsers.toml
            parsers.tsx
            parsers.typescript
            parsers.typst
            parsers.vim
            parsers.vimdoc
            parsers.yaml
          ]))
          nvim-treesitter-textobjects
          nvim-lspconfig
          nvim-cmp
          cmp-nvim-lsp
          cmp-buffer
          cmp-path
          cmp-cmdline
          luasnip
          cmp_luasnip
          lspkind-nvim
          vim-tmux-navigator
        ];

        extraConfig = ''
          luafile ${./init.lua}
        '';
      };
    };
}
