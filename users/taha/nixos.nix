{
  config,
  flakeName,
  inputs,
  lib,
  pkgs,
  pkgs-unstable,
  sharing,
  system,
  ...
}:

{
  programs = {
    _1password-gui.polkitPolicyOwners = [ "taha" ];
    fish.enable = true;
  };
  home-manager.startAsUserService = true;
  users.users.taha = {
    shell = pkgs.fish;
    uid = 1000;
    isNormalUser = true;
    hashedPasswordFile = config.sops.secrets."taha/shadow".path;
    extraGroups = [
      "audio"
      "video"
      "wheel"
    ]
    ++ lib.optionals config.networking.networkmanager.enable [
      "networkmanager"
    ]
    ++ lib.optionals config.virtualisation.libvirtd.enable [
      "kvm"
      "libvirtd"
      "qemu"
    ]
    ++ lib.optionals config.programs.gamemode.enable [
      "gamemode"
    ];
  };
  home-manager = {
    extraSpecialArgs = {
      inherit
        flakeName
        inputs
        pkgs-unstable
        sharing
        system
        ;
    };
    users.taha = {
      imports = [
        ./home.nix
      ]
      ++ (with inputs.self.homeModules; [
        anki
        cnf
        delta
        dolphin
        fastfetch
        fish
        fontconfig
        foot
        git
        gpu-screen-recorder
        gtk
        kdeconnect
        librewolf
        mangohud
        mpv
        obs-studio
        oo7
        rmpc
        solaar
        ssh
        stylix
        syncthing
        tailscale
        vicinae
        yazi
        ytdlp
        zed
      ])
      ++ (with sharing.profiles.home; [
        ai
        cloud
        creative
        development
        mediaplayer
        neovim
        sway
        tmux
      ]);
    };
  };
}
