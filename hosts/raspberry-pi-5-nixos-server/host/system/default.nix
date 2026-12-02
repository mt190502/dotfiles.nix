{ pkgs-unstable, ... }:

{
  services = {
    scx-loader.enable = false;
    k3s = {
      package = pkgs-unstable.k3s;
      nodeName = "srv-dev.mtaha.dev";
    };
    tailscale.extraUpFlags = [
      "--advertise-exit-node"
    ];
  };
}
