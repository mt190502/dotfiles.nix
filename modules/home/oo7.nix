{
  config,
  lib,
  osConfig ? null,
  pkgs,
  ...
}:

{
  config = lib.mkIf (osConfig != null && pkgs.stdenv.hostPlatform.isLinux) {
    assertions = [
      {
        assertion = osConfig.services.oo7.enable or false;
        message = "Home Manager module oo7 requires NixOS services.oo7.enable = true.";
      }
    ];
    xdg = {
      dataFile."dbus-1/services/org.kde.secretservicecompat.service".text = ''
        [D-BUS Service]
        Name=org.kde.secretservicecompat
        Exec=/bin/false
      '';
      portal = lib.mkIf (config.preferences.desktopenv == "sway") {
        extraPortals = with pkgs; [ oo7-portal ];
        config.sway."org.freedesktop.impl.portal.Secret" = "oo7-portal";
      };
    };
  };
}
