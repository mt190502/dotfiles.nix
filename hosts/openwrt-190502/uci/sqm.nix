# /etc/config/sqm, rendered by lib/uci.nix
[
  {
    _type = "queue";
    _name = "eth1";
    enabled = "0";
    interface = "eth0";
    download = "300000";
    upload = "35000";
    qdisc = "cake";
    script = "piece_of_cake.qos";
    linklayer = "none";
    debug_logging = "0";
    verbosity = "5";
  }
]
