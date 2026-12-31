# /etc/config/zapret2, rendered by lib/uci.nix
[
  {
    _type = "main";
    _name = "config";
    run_on_boot = "1";
    MODE_FILTER = "none";
    DISABLE_IPV6 = "0";
    NFQWS2_OPT = ''

      --comment=Strategy__ported_from_zapret1
      --filter-tcp=80
      --filter-l7=http
      --hostlist-exclude-domains=hetzner.com,hetzner.cloud,github.githubassets.com <HOSTLIST>
      --payload=http_req
      --lua-desync=fake:blob=fake_default_http:ip_ttl=2:ip6_ttl=2

      --new
      --filter-tcp=443
      --filter-l7=tls
      --hostlist-exclude-domains=hetzner.com,hetzner.cloud,github.githubassets.com <HOSTLIST>
      --payload=tls_client_hello
      --lua-desync=fake:blob=fake_default_tls:ip_ttl=2:ip6_ttl=2

      --new
      --filter-udp=443
      --filter-l7=quic
      --hostlist-exclude-domains=hetzner.com,hetzner.cloud,github.githubassets.com <HOSTLIST_NOAUTO>
      --payload=quic_initial
      --lua-desync=fake:blob=fake_default_quic:ip_ttl=2:ip6_ttl=2
    '';
  }
]
