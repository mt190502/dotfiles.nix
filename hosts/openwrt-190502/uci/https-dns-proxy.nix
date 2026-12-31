# /etc/config/https-dns-proxy, rendered by lib/uci.nix
[
  {
    _type = "main";
    _name = "config";
    dnsmasq_config_update = "*";
    force_dns = "0";
    force_dns_port = [
      "53"
      "853"
    ];
    force_dns_src_interface = [ "lan" ];
    procd_trigger_wan6 = "0";
  }
  {
    _type = "https-dns-proxy";
    resolver_url = "https://dns.adguard-dns.com/dns-query";
    bootstrap_dns = "94.140.14.140,94.140.14.141";
  }
  {
    _type = "https-dns-proxy";
    resolver_url = "https://cloudflare-dns.com/dns-query";
    bootstrap_dns = "1.1.1.1,1.0.0.1";
    listen_port = "5054";
    user = "nobody";
    group = "nogroup";
    listen_addr = "127.0.0.1";
  }
  {
    _type = "https-dns-proxy";
    resolver_url = "https://dns.quad9.net/dns-query";
    bootstrap_dns = "9.9.9.9";
    listen_port = "5055";
    user = "nobody";
    group = "nogroup";
    listen_addr = "127.0.0.1";
  }
  {
    _type = "https-dns-proxy";
    resolver_url = "https://dns.google/dns-query";
    bootstrap_dns = "8.8.8.8,8.8.4.4";
    listen_port = "5056";
    user = "nobody";
    group = "nogroup";
    listen_addr = "127.0.0.1";
  }
]
