{
  fetchurl,
  lib,
  stdenvNoCC,
  ...
}:

let
  remittor = fetchGit {
    url = "https://github.com/remittor/zapret-openwrt";
    rev = "124c9f7983dcd6fddf46d3e863fc67853017c4fd";
    ref = "master";
    shallow = true;
  };
in
stdenvNoCC.mkDerivation rec {
  pname = "zapret2-openwrt";
  version = "1.0.9";
  src = fetchurl {
    url = "https://github.com/bol-van/zapret2/releases/download/v${version}/zapret2-v${version}-openwrt-embedded.tar.gz";
    hash = "sha256-ek4R66m6CSdYHbWRtQVeVrvKg3b0PnvStqn6aWt1O+A=";
  };
  patches = [ "${remittor}/zapret2/patches/0001-Add-support-log-file-for-each-daemons.patch" ];
  installPhase = ''
    runHook preInstall
    z=$out/opt/zapret2
    r=${remittor}/zapret2
    mkdir -p $z/nfq2 $z/ip2net $z/mdig $z/tmp $z/init.d/openwrt/custom.d $z/ipset_def \
      $out/etc/init.d $out/etc/rc.d $out/etc/hotplug.d/iface $out/etc/uci-defaults $out/www
    install -m755 binaries/linux-mipsel/nfqws2 $z/nfq2/nfqws2
    install -m755 binaries/linux-mipsel/ip2net $z/ip2net/ip2net
    install -m755 binaries/linux-mipsel/mdig $z/mdig/mdig
    cp -r common lua files ipset blockcheck2.d blockcheck2.sh $z/
    cp -r init.d/openwrt/. $z/init.d/openwrt/
    cp -r $r/files/. $z/files/
    install -m755 init.d/openwrt/90-zapret2 $out/etc/hotplug.d/iface/90-zapret2
    install -m755 $r/init.d.sh $out/etc/init.d/zapret2
    ln -s ../init.d/zapret2 $out/etc/rc.d/S21zapret2
    install -m755 $r/uci-def-cfg.sh $out/etc/uci-defaults/zapret2-uci-def-cfg.sh
    for script in $r/*.sh; do
      [ "$(basename $script)" = init.d.sh ] || install -m755 $script $z/
    done
    cat > $z/update-pkg.sh <<'EOF'
    #!/bin/sh
    echo "zapret2 is built into the OpenWrt image; update packages/zapret2-openwrt.nix instead."
    exit 1
    EOF
    for list in zapret-hosts-google zapret-hosts-user zapret-hosts-user-exclude zapret-ip-exclude \
      zapret-hosts-auto cust1 cust2 cust3 cust4; do
      if [ -f $r/ipset/$list.txt ]; then cp $r/ipset/$list.txt $z/ipset/; else : > $z/ipset/$list.txt; fi
    done
    for n in 10 20 50 60 90; do
      if [ -f $r/custom.d/$n-script.sh ]; then cp $r/custom.d/$n-script.sh $z/init.d/openwrt/custom.d/
      else : > $z/init.d/openwrt/custom.d/$n-script.sh; fi
    done
    cp $r/ipset/zapret*.txt $z/ipset_def/
    for dir in $z/ipset $z/ipset_def; do
      grep -v : $dir/zapret-ip-exclude.txt > $dir/zapret-ip-exclude.txt.v4 || true
      grep : $dir/zapret-ip-exclude.txt > $dir/zapret-ip-exclude6.txt || true
      mv $dir/zapret-ip-exclude.txt.v4 $dir/zapret-ip-exclude.txt
    done
    cp $r/config.default $z/config.default
    chmod -R u+w,go-w $z
    chmod 644 $z/ipset/*.txt $z/ipset_def/*.txt $z/init.d/openwrt/custom.d/*.sh $z/config.default
    cp -r ${remittor}/luci-app-zapret2/htdocs/. $out/www/
    chmod -R u+w $out/www
    substituteInPlace $out/www/luci-static/resources/view/zapret2/tools.js \
      --replace-fail "let pdict = this.decode_pkg_list(res.stdout);" \
        "let pdict = this.decode_pkg_list(res.stdout); if (!pdict[this.appName]) { pdict[this.appName] = '${version}'; pdict['luci-app-' + this.appName] = '${version}'; }"
    cp -r ${remittor}/luci-app-zapret2/root/. $out/
    {
      echo "# The ImageBuilder copies files without their modes; restore zapret2's executables."
      (cd $out && find . -type f -perm -u+x | sort | sed 's|^\./|chmod +x /|')
      echo "exit 0"
    } > $out/etc/uci-defaults/85-zapret2
    runHook postInstall
  '';
  dontFixup = true;
  meta = {
    description = "zapret2 DPI bypass with its LuCI app as OpenWrt image files for mipsel routers";
    homepage = "https://github.com/bol-van/zapret2";
    license = lib.licenses.mit;
  };
}
