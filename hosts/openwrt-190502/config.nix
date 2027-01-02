{ inputs, ... }:

{
  platform = "openwrt";
  profile = "asus_rt-ax53u";
  deployHost = "root@192.168.1.1";
  sshKeys = [ "taha" ];
  packages = [
    "btop"
    "coreutils-sleep"
    "coreutils-sort"
    "curl"
    "ethtool"
    "git-http"
    "gzip"
    "iperf"
    "iperf3"
    "iptables-zz-legacy"
    "iwinfo"
    "kmod-lib-lzo"
    "kmod-nft-bridge"
    "kmod-nft-queue"
    "luci"
    "luci-app-https-dns-proxy"
    "luci-app-sqm"
    "luci-app-wol"
    "luci-ssl"
    "ncat"
    "prometheus-node-exporter-lua"
    "rsync"
    "speedtestcpp"
    "tang"
    "tc-tiny"
    "tcpdump"
    "ucode-mod-bpf"
    "ucode-mod-socket"
    "unzip"
    "vim"
    "wakeonlan"
  ]
  ++ inputs.flowmon.lib.openwrtPackages;
  disabledServices = [ ];
  extraFiles = [
    "zapret2-openwrt"
    (
      { pkgs, arch }:
      inputs.flowmon.lib.openwrtFiles {
        inherit pkgs;
        byteOrder = inputs.flowmon.lib.byteOrder arch;
        settings = {
          alert_url = "http://192.168.1.200:30880/gotify_webhook";
          alert_link = "http://192.168.1.200:30300/d/openwrt-flowmon";
        };
      }
    )
  ];
}
