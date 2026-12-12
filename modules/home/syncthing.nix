{
  pkgs,
  ...
}:

{
  services.syncthing = {
    enable = true;
    tray = {
      enable = true;
      package = pkgs.syncthingtray-minimal.overrideAttrs (_: {
        doCheck = false;
      });
    };
  };
}
