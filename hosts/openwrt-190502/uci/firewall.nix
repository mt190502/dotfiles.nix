# /etc/config/firewall, rendered by lib/uci.nix
[
  {
    _type = "defaults";
    input = "REJECT";
    output = "ACCEPT";
    forward = "REJECT";
    synflood_protect = "1";
  }
  {
    _type = "zone";
    name = "lan";
    network = [ "lan" ];
    input = "ACCEPT";
    output = "ACCEPT";
    forward = "ACCEPT";
  }
  {
    _type = "zone";
    name = "wan";
    network = [
      "wan"
      "wan6"
    ];
    input = "REJECT";
    output = "ACCEPT";
    forward = "REJECT";
    masq = "1";
    mtu_fix = "1";
  }
  {
    _type = "forwarding";
    src = "lan";
    dest = "wan";
  }
  {
    _type = "rule";
    name = "Allow-DHCP-Renew";
    src = "wan";
    proto = "udp";
    dest_port = "68";
    target = "ACCEPT";
    family = "ipv4";
  }
  {
    _type = "rule";
    name = "Allow-Ping";
    src = "wan";
    proto = "icmp";
    icmp_type = "echo-request";
    family = "ipv4";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-IGMP";
    src = "wan";
    proto = "igmp";
    family = "ipv4";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-DHCPv6";
    src = "wan";
    proto = "udp";
    dest_port = "546";
    family = "ipv6";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-MLD";
    src = "wan";
    proto = "icmp";
    src_ip = "fe80::/10";
    icmp_type = [
      "130/0"
      "131/0"
      "132/0"
      "143/0"
    ];
    family = "ipv6";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-ICMPv6-Input";
    src = "wan";
    proto = "icmp";
    icmp_type = [
      "echo-request"
      "echo-reply"
      "destination-unreachable"
      "packet-too-big"
      "time-exceeded"
      "bad-header"
      "unknown-header-type"
      "router-solicitation"
      "neighbour-solicitation"
      "router-advertisement"
      "neighbour-advertisement"
    ];
    limit = "1000/sec";
    family = "ipv6";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-ICMPv6-Forward";
    src = "wan";
    dest = "*";
    proto = "icmp";
    icmp_type = [
      "echo-request"
      "echo-reply"
      "destination-unreachable"
      "packet-too-big"
      "time-exceeded"
      "bad-header"
      "unknown-header-type"
    ];
    limit = "1000/sec";
    family = "ipv6";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-IPSec-ESP";
    src = "wan";
    dest = "lan";
    proto = "esp";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-ISAKMP";
    src = "wan";
    dest = "lan";
    dest_port = "500";
    proto = "udp";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-metrics-192.168.1.200";
    src = "lan";
    src_ip = "192.168.1.200";
    proto = "tcp";
    dest_port = "9100";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Allow-metrics-192.168.1.201";
    src = "lan";
    src_ip = "192.168.1.201";
    proto = "tcp";
    dest_port = "9100";
    target = "ACCEPT";
  }
  {
    _type = "rule";
    name = "Block-metrics-others";
    src = "lan";
    proto = "tcp";
    dest_port = "9100";
    target = "REJECT";
  }
]
