{ pkgs, ... }:

with pkgs;
{
  virtualisation.waydroid = {
    enable = true;
    package = waydroid-nftables;
  };
  environment.systemPackages = [
    waydroid-helper
    wl-clipboard
  ];
}
