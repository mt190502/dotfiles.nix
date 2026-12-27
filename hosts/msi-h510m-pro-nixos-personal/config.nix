{
  stateVersion = "25.11";
  platform = "nixos";
  arch = "x86_64-linux";
  users = [
    "taha"
    "rose"
    "eyay"
  ];
  modules = [
    "clevis"
    "evolution"
    "fontconfig"
    "gpu-screen-recorder"
    "initrd-tools"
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
    "solaar"
    "steam"
    "tlp"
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
