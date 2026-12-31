# /etc/config/system, rendered by lib/uci.nix
[
  {
    _type = "system";
    hostname = "openwrt-190502";
    timezone = "<+03>-3";
    ttylogin = "0";
    log_size = "128";
    urandom_seed = "0";
    compat_version = "1.1";
    zonename = "Europe/Istanbul";
    log_proto = "udp";
    conloglevel = "8";
    cronloglevel = "7";
  }
  {
    _type = "timeserver";
    _name = "ntp";
    server = [
      "0.openwrt.pool.ntp.org"
      "1.openwrt.pool.ntp.org"
      "2.openwrt.pool.ntp.org"
      "3.openwrt.pool.ntp.org"
    ];
  }
  {
    _type = "led";
    _name = "led_usb";
    name = "USB";
    sysfs = "blue:usb";
    trigger = "usbport";
    port = [ "usb1-port2" ];
  }
  {
    _type = "led";
    _name = "led_wlan2g";
    name = "WiFi 2.4GHz";
    sysfs = "mt76-phy0";
    trigger = "phy0tpt";
  }
  {
    _type = "led";
    _name = "led_wlan5g";
    name = "WiFi 5GHz";
    sysfs = "mt76-phy1";
    trigger = "phy1tpt";
  }
]
