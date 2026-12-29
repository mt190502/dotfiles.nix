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
  users.users.slopuser = {
    shell = pkgs.fish;
    uid = 1002;
    hashedPasswordFile = config.sops.secrets."slopuser/shadow".path;
    isNormalUser = true;
    extraGroups = [
      "audio"
      "video"
    ]
    ++ lib.optionals config.networking.networkmanager.enable [
      "networkmanager"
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
    users.slopuser = {
      imports = [
        ./default.nix
      ]
      ++ (with inputs.self.homeModules; [
        fish
      ]);
    };
  };
}
