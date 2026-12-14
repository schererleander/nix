{
  flake.modules.homeManager.tmux =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.lazygit ];

      programs.tmux = {
        enable = true;
        prefix = "C-a";
        mouse = true;
        keyMode = "vi";
        baseIndex = 1;
        escapeTime = 10;
        focusEvents = true;
        historyLimit = 50000;
        terminal = "tmux-256color";
        plugins = with pkgs.tmuxPlugins; [
          vim-tmux-navigator
          yank
        ];
        extraConfig = ''
          set -as terminal-features ",*:RGB"
          set -as terminal-features ",*:usstyle"
          set -g renumber-windows on
          set -g detach-on-destroy off
          set -g set-clipboard on

          bind v split-window -h -c "#{pane_current_path}"
          bind s split-window -v -c "#{pane_current_path}"
          bind c new-window -c "#{pane_current_path}"
          bind S choose-tree -Zs
          bind -r H resize-pane -L 5
          bind -r J resize-pane -D 5
          bind -r K resize-pane -U 5
          bind -r L resize-pane -R 5
          bind g display-popup -E -w 90% -h 90% -d "#{pane_current_path}" lazygit
          bind r source-file ~/.config/tmux/tmux.conf \; display "reloaded"

          bind -T copy-mode-vi v send -X begin-selection
          bind -T copy-mode-vi C-v send -X rectangle-toggle

          # red on prefix, blue in copy mode
          set -g status-position top
          set -g status-justify centre
          set -g status-style "bg=default fg=#7c6f64"
          set -g status-left-length 20
          set -g status-right-length 20
          set -g status-left "#{?client_prefix,#[fg=#fb4934],#{?pane_in_mode,#[fg=#83a598],#[fg=#fabd2f]}}#S"
          set -g status-right "#[fg=#7c6f64]#h"
          set -g window-status-separator "    "
          set -g window-status-format "#[fg=#504945]#I #[fg=#7c6f64]#W"
          set -g window-status-current-format "#[fg=#{?client_prefix,#fb4934,#{?pane_in_mode,#83a598,#d79921}}]#I #[fg=#ebdbb2 underscore us=#{?client_prefix,#fb4934,#{?pane_in_mode,#83a598,#fabd2f}}]#W"

          set -g pane-border-style "fg=#3c3836"
          set -g pane-active-border-style "fg=#7c6f64"
          set -g message-style "bg=default fg=#fabd2f"
          set -g mode-style "bg=#504945 fg=#ebdbb2"
        '';
      };
    };
}
