{
  fileSystems = {
    "/home/rose/win" = {
      device = "192.168.1.200:/mnt/ssd/nfs/win";
      fsType = "nfs";
      options = [
        "nfsvers=4"
        "noauto"
        "nofail"
        "x-systemd.automount"
      ];
    };
    "/mnt/torrenting" = {
      device = "192.168.1.200:/mnt/ssd/data/torrenting";
      fsType = "nfs";
      options = [
        "nfsvers=4"
        "noauto"
        "nofail"
        "x-systemd.automount"
      ];
    };
    "/mnt/nfs" = {
      device = "192.168.1.200:/mnt/ssd/nfs";
      fsType = "nfs";
      options = [
        "nfsvers=4"
        "noauto"
        "nofail"
        "x-systemd.automount"
      ];
    };
  };
  home-manager.startAsUserService = true;
  networking.modemmanager.enable = false;
  services = {
    orca.enable = false;
    scx-loader.config.default_sched = "scx_lavd";
  };
  systemd.oomd.enableUserSlices = true;
  xdg.autostart.enable = true;
}
