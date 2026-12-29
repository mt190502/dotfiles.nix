{ config, lib, ... }:

{
  boot = {
    extraModprobeConfig = ''
      # KVM Configuration
      options kvm_intel nested=1
      options kvm_intel emulate_invalid_guest_state=0
      options kvm ignore_msrs=1

      # v4l2loopback Configuration
      options v4l2loopback devices=2
      options v4l2loopback video_nr=0,1
      options v4l2loopback card_label="Dummy Output,OBS Virtual Camera"
      options v4l2loopback exclusive_caps=1
    '';
    extraModulePackages = with config.boot.kernelPackages; [
      nct6687d
      v4l2loopback
    ];
    initrd = {
      availableKernelModules = [
        "ahci"
        "nvme"
        "xhci_pci"
      ];
      kernelModules = [
        "e1000e"
        "kvm-intel"
        "nct6687"
      ];
      systemd.network = {
        networks."10-eth" = {
          networkConfig = {
            DHCP = lib.mkForce "no";
            IPv6AcceptRA = false;
            LinkLocalAddressing = "no";
          };
          address = [ "192.168.1.50/24" ];
          gateway = [ "192.168.1.1" ];
        };
        wait-online.timeout = 15;
      };
      services.udev.rules = ''
        SUBSYSTEM=="pci", KERNEL=="0000:00:14.0", RUN+="/bin/sh -c 'echo disabled > /sys/bus/pci/devices/0000:00:14.0/power/wakeup'"
      '';
    };
    kernelParams = [
      "intel_iommu=on"
      "iommu=pt"
    ];
  };
}
