{
  stateVersion = "25.11";
  platform = "nixos";
  arch = "x86_64-linux";
  users = [
    "taha"
    "rose"
  ];
  modules = [
    "evolution"
    "fontconfig"
    "gpu-screen-recorder"
    "ihtc"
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
    "solaar"
    "steam"
    "tlp"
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
