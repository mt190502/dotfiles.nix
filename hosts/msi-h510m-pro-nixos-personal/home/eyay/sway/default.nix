# _ keeps statix/deadnix happy: the module takes its argument but uses none.
_:

{
  wayland.windowManager.sway.config = {
    # Same monitors as this host's taha configuration: HDMI-A-1 left at
    # 1920x1080 (offset for the 1440p panel's height), DP-3 right at 2560x1440.
    output = {
      "HDMI-A-1" = {
        mode = "1920x1080";
        position = "0,360";
      };
      "DP-3" = {
        mode = "2560x1440";
        position = "1920,0";
      };
    };
  };
}
