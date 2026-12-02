{
  programs.solaar = {
    enable = true;
    userService = {
      enable = true;
      window = "hide";
      batteryIcons = "regular";
      extraArgs = [ "--restart-on-wake-up" ];
    };
  };
}
