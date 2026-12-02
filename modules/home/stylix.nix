{
  config,
  inputs,
  lib,
  pkgs,
  system,
  ...
}:

{
  imports = [ inputs.stylix.homeModules.stylix ];
  options.stylix = {
    customColors = lib.mkOption {
      type = with lib.types; attrsOf (attrsOf str);
      default = with config.lib.stylix.colors; {
        withHashtag = rec {
          active = withHashtag.base03;
          background = withHashtag.base00;
          border = active;
          inactive = withHashtag.base01;
          subtext = withHashtag.base04;
          text = withHashtag.base05;
          urgent = withHashtag.base08;
        };
        withHex = rec {
          active = base03-hex;
          background = base00-hex;
          border = active;
          inactive = base01-hex;
          subtext = base04-hex;
          text = base05-hex;
          urgent = base08-hex;
        };
        raw = rec {
          active = base03;
          background = base00;
          border = active;
          inactive = base01;
          subtext = base04;
          text = base05;
          urgent = base08;
        };
        description = "Custom colors to be used in stylix.";
      };
    };
  };
  config = {
    home.pointerCursor.enable = lib.mkIf config.stylix.enable true;
    fontcfg = lib.mkForce {
      monospace = {
        inherit (config.stylix.fonts.monospace) name package;
        # name = "Scientifica Nerd Font";
        # package = pkgs.scientifica.overrideAttrs (o: {
        #   nativeBuildInputs = [ pkgs.nerd-font-patcher ];
        #   postInstall = ''
        #     mkdir -p $out/share/fonts/truetype/{scientifica,scientifica-nerd}
        #     mv $out/share/fonts/truetype/*.ttf $out/share/fonts/truetype/scientifica/
        #     for f in $out/share/fonts/truetype/scientifica/*.ttf; do
        #       nerd-font-patcher --complete --outputdir $out/share/fonts/truetype/scientifica-nerd/ $f
        #     done
        #   '';
        # });
      };
      sansSerif = {
        inherit (config.stylix.fonts.sansSerif) name package;
      };
      serif = {
        inherit (config.stylix.fonts.serif) name package;
      };
      sizes = {
        inherit (config.stylix.fonts.sizes) applications terminal;
      };
    };
    cursorcfg = lib.mkForce {
      inherit (config.stylix.cursor) name size package;
    };
    iconthemecfg = lib.mkForce {
      inherit (config.stylix.icons) dark light package;
    };
    stylix = {
      enable = lib.mkIf (lib.hasSuffix "linux" system) true;
      autoEnable = false;
      overlays.enable = false;
      cursor = {
        package = pkgs.adwaita-icon-theme;
        name = "Adwaita";
        size = 16;
      };
      fonts = rec {
        monospace = {
          name = "MesloLGS NF";
          package = pkgs.meslo-lgs-nf;
        };
        sansSerif = {
          name = "Ubuntu Nerd Font Medium";
          package = inputs.self.packages."${pkgs.stdenv.hostPlatform.system}".ubuntu-fonts-google;
        };
        serif = sansSerif;
        sizes = {
          applications = 10;
          terminal = 9;
        };
      };
      icons = {
        enable = true;
        package = pkgs.papirus-icon-theme;
        light = "Papirus-Light";
        dark = "Papirus-Dark";
      };
      polarity = "dark";
      targets = {
        anki.enable = true;
        fish.enable = true;
        font-packages.enable = true;
        fontconfig.enable = true;
        foot.enable = true;
        gnome = {
          enable = true;
          colors.enable = false;
          fonts.enable = false;
          image.enable = false;
          imageScalingMode.enable = false;
        };
        gtk.enable = true;
        hyprland.enable = false;
        kde.enable = false;
        librewolf = {
          enable = true;
          profileNames = [ "main" ];
        };
        mpv.enable = true;
        neovide.enable = true;
        neovim.enable = true;
        nixvim.enable = true;
        opencode.enable = true;
        qt.enable = false;
        sway.enable = false;
        swaylock.enable = false;
        swaync.enable = false;
        tmux.enable = true;
        waybar.enable = false;
        yazi.enable = true;
      };
    };
  };
}
