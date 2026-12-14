{
  flake.modules.homeManager.lsp =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        go
        gopls
        nixd
        nixfmt
        lua-language-server
        stylua
        clang-tools
        texlab
        tinymist
        pyright
        ruff
        rust-analyzer
        rustfmt
        typescript-language-server
        tailwindcss-language-server
        vscode-langservers-extracted
        bash-language-server
        shellcheck
        shfmt
        yaml-language-server
        taplo
        marksman
      ];
    };
}
