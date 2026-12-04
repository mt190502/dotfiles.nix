{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];
  config = {
    boot = {
      lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        configurationLimit = 10;
        # settings = {
        #   default = "@saved";
        # };
      };
      loader.systemd-boot.enable = lib.mkForce false;
    };
    environment.systemPackages = [
      pkgs.sbctl
    ];
  };
}
