{ inputs, ... }:

{
  imports = [ inputs.slop.nixosModules.default ];
  programs.slop = {
    enable = true;
    kdeConnect.enable = false;
  };
  xdg.portal.wlr.enable = false;
}
