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
  programs.fish.enable = true;
  # swaylock (Mod+L) authenticates against the user's password.
  security.pam.services.swaylock = { };

  users.users.eyay = {
    shell = pkgs.fish;
    uid = 1003;
    hashedPasswordFile = config.sops.secrets."eyay/shadow".path;
    isNormalUser = true;
    extraGroups = [
      "audio"
      "video"
      "wheel"
    ]
    ++ lib.optionals config.networking.networkmanager.enable [
      "networkmanager"
    ];
  };
  home-manager = {
    useGlobalPkgs = false;
    extraSpecialArgs = {
      inherit
        flakeName
        inputs
        pkgs-unstable
        sharing
        system
        ;
    };
    users.eyay = {
      imports = [ ./default.nix ];
    };
  };
}
