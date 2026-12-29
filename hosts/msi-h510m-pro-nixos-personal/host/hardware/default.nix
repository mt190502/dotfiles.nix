{ lib, pkgs, ... }:

rec {
  hardware = {
    amdgpu.overdrive = {
      enable = true;
      # Driver default (0xfff7bfff) plus only PP_OVERDRIVE_MASK (0x4000). The
      # NixOS default (0xfffd7fff) also turns off GFXOFF and stutter mode.
      ppfeaturemask = "0xfff7ffff";
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    cpu.intel.updateMicrocode = lib.mkDefault hardware.enableRedistributableFirmware;
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [ intel-media-driver ];
    };
    logitech.wireless.enable = true;
  };
  powerManagement = {
    cpuFreqGovernor = "powersave";
  };
  programs.gamemode.settings.gpu.gpu_device = 2;
}
