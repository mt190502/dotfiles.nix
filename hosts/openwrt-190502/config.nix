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
  ];
  disabledServices = [ ];
  extraFiles = [ "zapret2-openwrt" ];
}
