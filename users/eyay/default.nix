{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Keybindings adapted from profiles/home/sway/sway.nix; look and feel stays
  # sway's own defaults (default swaybar, default borders, no gaps).
  inherit (lib) getExe getExe';
  modifier = "Mod4";
  altMod = "Mod1";
  menu = getExe pkgs.fuzzel;
  playerctl = getExe pkgs.playerctl;
  wpctl = getExe' pkgs.wireplumber "wpctl";
  grim = getExe pkgs.grim;
  slurp = getExe pkgs.slurp;
  swaylock = getExe pkgs.swaylock;
  swaynag = getExe' pkgs.sway "swaynag";
  wl-copy = getExe' pkgs.wl-clipboard "wl-copy";
  shotRegion = "exec ${grim} -g \"\$(${slurp})\" - | ${wl-copy}";
  shotAll = "exec ${grim} - | ${wl-copy}";
in
{
  programs.home-manager.enable = true;
  home = {
    ########################################
    #
    ## Home Manager Required Variables
    #
    ########################################
    stateVersion = "25.11";
    username = "eyay";

    ########################################
    #
    ## Packages
    #
    ########################################
    # Everything the session needs; nothing here runs a daemon, so idle RAM
    # stays at sway + swaybar + the terminal. Explicit pkgs. so the shortcut
    # tool paths below cannot shadow the package names.
    packages = [
      pkgs.btop
      pkgs.sway
      pkgs.foot
      pkgs.fuzzel
      pkgs.grim
      pkgs.playerctl
      pkgs.slurp
      pkgs.swaylock
      pkgs.wireplumber
      pkgs.wl-clipboard
    ];
  };

  ########################################
  #
  ## Shell
  #
  ########################################
  programs.fish = {
    enable = true;
    # The two shortcuts from modules/home/fish.nix, without the rest of that
    # module's tooling: enter a nix shell, with or without unfree packages.
    functions = {
      shell = "nix shell nixpkgs#$argv";
      ufshell = "NIXPKGS_ALLOW_UNFREE=1 nix shell --impure nixpkgs#$argv";
    };
  };

  ########################################
  #
  ## Window Manager
  #
  ########################################
  wayland.windowManager.sway = {
    enable = true;
    config = {
      inherit modifier menu;
      terminal = "foot";

      # The default swaybar (workspaces, default colours, no status command).
      bars = [ { } ];

      input."type:keyboard" = {
        xkb_layout = "us,tr";
        xkb_numlock = "enabled";
      };

      keybindings = {
        #~~~ modes
        "${modifier}+r" = "mode 'resize'";
        "${modifier}+shift+s" = "mode 'screenshot'";

        #~~~ focus
        "${modifier}+Left" = "focus left";
        "${modifier}+Down" = "focus down";
        "${modifier}+Up" = "focus up";
        "${modifier}+Right" = "focus right";

        #~~~ movement
        "${modifier}+Shift+Left" = "move left";
        "${modifier}+Shift+Down" = "move down";
        "${modifier}+Shift+Up" = "move up";
        "${modifier}+Shift+Right" = "move right";

        #~~~ window
        "${modifier}+f" = "fullscreen";
        "${modifier}+space" = "input type:keyboard xkb_switch_layout next";
        "${modifier}+Shift+space" = "floating toggle";
        "${modifier}+shift+1" = "move container to workspace number 1";
        "${modifier}+shift+2" = "move container to workspace number 2";
        "${modifier}+shift+3" = "move container to workspace number 3";
        "${modifier}+shift+4" = "move container to workspace number 4";
        "${modifier}+${altMod}+shift+1" = "move container to workspace number 5";
        "${modifier}+${altMod}+shift+2" = "move container to workspace number 6";
        "${modifier}+${altMod}+shift+3" = "move container to workspace number 7";
        "${modifier}+${altMod}+shift+4" = "move container to workspace number 8";

        #~~~ workspace
        "${modifier}+s" = "layout stacking";
        "${modifier}+w" = "layout tabbed";
        "${modifier}+e" = "layout toggle split";
        "${modifier}+1" = "workspace number 1";
        "${modifier}+2" = "workspace number 2";
        "${modifier}+3" = "workspace number 3";
        "${modifier}+4" = "workspace number 4";
        "${modifier}+${altMod}+1" = "workspace number 5";
        "${modifier}+${altMod}+2" = "workspace number 6";
        "${modifier}+${altMod}+3" = "workspace number 7";
        "${modifier}+${altMod}+4" = "workspace number 8";

        #~~~ sound
        "XF86AudioRaiseVolume" = "exec ${wpctl} set-volume @DEFAULT_SINK@ 5%+ --limit 1.5";
        "XF86AudioLowerVolume" = "exec ${wpctl} set-volume @DEFAULT_SINK@ 5%- --limit 1.5";
        "XF86AudioMute" = "exec ${wpctl} set-mute @DEFAULT_SINK@ toggle";
        "XF86AudioMicMute" = "exec ${wpctl} set-source-mute @DEFAULT_SOURCE@ toggle";

        #~~~ playerctl
        "XF86AudioPlay" = "exec ${playerctl} play-pause";
        "XF86AudioPause" = "exec ${playerctl} play-pause";
        "XF86AudioNext" = "exec ${playerctl} next";
        "XF86AudioPrev" = "exec ${playerctl} previous";
        "${altMod}+Left" = "exec ${playerctl} previous";
        "${altMod}+Right" = "exec ${playerctl} next";

        #~~~ sway
        "${modifier}+Shift+r" = "reload";
        "${modifier}+q" = "kill";
        "${modifier}+Shift+e" =
          "exec ${swaynag} -t warning -m 'Exit sway? This will end the Wayland session.' -b 'Yes, exit sway' 'swaymsg exit'";

        #~~~ other
        "${modifier}+Return" = "exec foot";
        "${modifier}+l" = "exec ${swaylock}";
        "${modifier}+d" = "exec ${menu}";
      };

      modes = {
        resize = {
          "Right" = "resize shrink width  10 px or 10 ppt";
          "Up" = "resize grow   height 10 px or 10 ppt";
          "Down" = "resize shrink height 10 px or 10 ppt";
          "Left" = "resize grow   width  10 px or 10 ppt";
          "Return" = "mode 'default'";
          "Escape" = "mode 'default'";
          "${modifier}+r" = "mode 'default'";
        };
        screenshot = {
          "${modifier}+shift+s" = "${shotRegion}; mode 'default'";
          "a" = "${shotAll}; mode 'default'";
          "f" = "${shotRegion}; mode 'default'";
          "Return" = "mode 'default'";
          "Escape" = "mode 'default'";
        };
      };
    };
  };
}
