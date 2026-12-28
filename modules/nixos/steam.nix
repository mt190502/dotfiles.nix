{ pkgs, pkgs-unstable, ... }:

{
  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      extraEnv.MANGOHUD = true;
    };
    extest.enable = true;
    extraCompatPackages = with pkgs-unstable; [
      proton-ge-bin
    ];
    extraPackages = with pkgs; [
      mangohud
    ];
  };
}
