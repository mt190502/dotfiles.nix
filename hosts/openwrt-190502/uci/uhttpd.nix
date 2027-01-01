# /etc/config/uhttpd, rendered by lib/uci.nix
[
  {
    _type = "uhttpd";
    _name = "main";
    listen_http = [
      "192.168.1.1:80"
      "[::1]:80"
    ];
    listen_https = [
      "192.168.1.1:443"
      "[::1]:443"
    ];
    redirect_https = "1";
    home = "/www";
    rfc1918_filter = "1";
    max_requests = "3";
    max_connections = "100";
    cert = "/etc/uhttpd.crt";
    key = "/etc/uhttpd.key";
    cgi_prefix = "/cgi-bin";
    lua_prefix = [ "/cgi-bin/luci=/usr/lib/lua/luci/sgi/uhttpd.lua" ];
    script_timeout = "60";
    network_timeout = "30";
    http_keepalive = "20";
    tcp_keepalive = "1";
    ubus_prefix = "/ubus";
    ucode_prefix = [ "/cgi-bin/luci=/usr/share/ucode/luci/uhttpd.uc" ];
  }
  {
    _type = "cert";
    _name = "defaults";
    days = "397";
    key_type = "ec";
    bits = "2048";
    ec_curve = "P-384";
    country = "ZZ";
    state = "Somewhere";
    location = "Unknown";
    commonname = "OpenWrt";
  }
]
