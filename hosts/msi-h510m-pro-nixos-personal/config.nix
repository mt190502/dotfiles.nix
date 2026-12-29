{
  stateVersion = "25.11";
  platform = "nixos";
  arch = "x86_64-linux";
  users = [
    "taha"
    "rose"
    "slopuser"
    "eyay"
  ];
  modules = [
    "clevis"
    "evolution"
    "fontconfig"
    "gamemode"
    "gpu-screen-recorder"
    "initrd-tools"
    "lact"
    "lanzaboote"
    "lexipop"
    "libvirt"
    "mate-polkit"
    "modprobed-db"
    "onepassword"
    "pipewire"
    "podman"
    "plasma"
    "printer"
    "slop"
    "solaar"
    "steam"
    "waydroid"
  ];
  profiles = [ "extra" ];
  nixSettings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };
  extraConfig = _: { };
}
