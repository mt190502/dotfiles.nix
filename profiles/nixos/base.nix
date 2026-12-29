{ lib, pkgs, ... }:

{
  boot = {
    initrd = {
      availableKernelModules = [
        "usbhid"
      ];
      kernelModules = [
        "dm-snapshot"
        "cryptd"
      ];
    };
    kernel.sysctl = {
      "net.bridge.bridge-nf-call-ip6tables" = 1;
      "net.bridge.bridge-nf-call-iptables" = 1;
      "net.ipv6.conf.all.forwarding" = 1;
      "net.ipv4.conf.all.src_valid_mark" = 1;
      "net.ipv4.ip_forward" = 1;
    };
    kernelPackages = pkgs.linuxPackages;
    kernelParams = [
      "rw"
      "loglevel=3"
      "skew_tick=1"
      "net.ifnames=0"
    ];
    loader = {
      grub.enable = false;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi";
      };
    };
    supportedFilesystems = [
      "ext4"
      "vfat"
    ];
    tmp.cleanOnBoot = true;
  };
  console = {
    font = "eurlatgr";
    keyMap = lib.mkForce "us";
    useXkbConfig = false;
  };
  environment.systemPackages = with pkgs; [
    lm_sensors
    psmisc
    vim
  ];
  networking = {
    firewall = {
      enable = true;
      allowedTCPPorts = [ ];
      allowedUDPPorts = [ ];
      allowedTCPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
      allowedUDPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
    };
    interfaces.eth0.wakeOnLan.enable = true;
    networkmanager = {
      enable = true;
      ensureProfiles = {
        profiles = {
          eth0 = {
            connection = {
              id = "eth0";
              type = "ethernet";
              interface-name = "eth0";
              autoconnect = true;
            };
            ipv4 = {
              method = "auto";
            };
            ipv6 = {
              addr-gen-mode = "stable-privacy";
              method = "auto";
            };
            ethernet = {
              wake-on-lan = 64;
            };
          };
        };
      };
    };
  };
  nix = {
    daemonCPUSchedPolicy = "batch";
    daemonIOSchedPriority = 7;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    settings = {
      auto-optimise-store = true;
      min-free = 5 * 1000 * 1000 * 1000; # ~ 5GiB
      max-free = 10 * 1000 * 1000 * 1000; # ~ 10GiB
      substituters = [
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
  };
  services = {
    fstrim = {
      enable = true;
      interval = "weekly";
    };
    journald.settings.Journal = {
      SystemMaxUse = "1G";
      MaxRetentionSec = "1month";
    };
    scx-loader = {
      enable = lib.mkDefault false;
      config.default_sched = lib.mkDefault "scx_bpfland";
    };
  };
  time = {
    hardwareClockInLocalTime = false;
    timeZone = "Europe/Istanbul";
  };
}
