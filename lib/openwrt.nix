# OpenWrt hosts: hosts/<name>/config.nix with platform = "openwrt" becomes
#   packages.x86_64-linux.<name>  the firmware image (ImageBuilder binaries only run on x86_64-linux)
#   apps.x86_64-linux.<name>      nix run .#<name> -- [--build | --dry-run | --deploy]
#
# config.nix options:
#   profile           ImageBuilder device profile, e.g. "asus_rt-ax53u" (required)
#   release           OpenWrt release (default: the latest one nix-openwrt-imagebuilder knows)
#   target, variant   pin these when a profile matches more than one target
#   packages          extra OpenWrt packages; "-name" removes a default one
#   disabledServices  /etc/init.d services to disable in the image
#   rootFsPartSize    CONFIG_TARGET_ROOTFS_PARTSIZE for targets that use it
#   extraFiles        trees copied into the image: a name from packages/, a derivation or path,
#                     or a function { pkgs, arch } -> one of those (arch is e.g. "mipsel_24kc")
#   sshKeys           users from users/keys.nix whose keys go to /etc/dropbear/authorized_keys
#   deployHost        ssh destination for --dry-run and --deploy, e.g. "root@192.168.1.1"
# config.nix may also be a function { inputs, ... }: { ... } to use flake inputs in these.
#
# Files, all optional: hosts/<name>/files (copied as is), hosts/<name>/uci/<package>.nix
# (/etc/config/<package>, rendered by lib/uci.nix) and hosts/<name>/secrets (sops-encrypted,
# decrypted by the app and added last). Later sources win.
{
  inputs,
  lib,
  keys,
  hostsDir,
}:

let
  ib = inputs.openwrt-imagebuilder;
  uci = import ./uci.nix { inherit lib; };
  hostDir = name: hostsDir + "/${name}";

  secretsDir = builtins.getEnv "OPENWRT_SECRETS_DIR";
  hasSecrets = name: builtins.pathExists (hostDir name + "/secrets");

  # Images of hosts with secrets exist only inside `nix run` (an --impure build).
  buildable = name: !(hasSecrets name) || secretsDir != "";

  device =
    pkgs: cfg:
    let
      profiles = ib.lib.profiles (
        { inherit pkgs; } // lib.optionalAttrs (cfg ? release) { inherit (cfg) release; }
      );
      match =
        if cfg ? target && cfg ? variant then
          (profiles.identifyProfile cfg.profile)
          // {
            inherit (cfg) target variant;
          }
        else
          profiles.identifyProfile cfg.profile;
    in
    match // { arch = profiles.allProfiles.${match.target}.${match.variant}.arch_packages; };

  image =
    pkgs: name: cfg:
    let
      dev = device pkgs cfg;
      extraFile =
        f:
        if builtins.isString f then
          inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.${f}
        else if builtins.isFunction f then
          f {
            inherit pkgs;
            inherit (dev) arch;
          }
        else
          f;
      uciFiles = lib.optionalAttrs (builtins.pathExists (hostDir name + "/uci")) (
        builtins.readDir (hostDir name + "/uci")
      );
      sources =
        map extraFile (cfg.extraFiles or [ ])
        ++ lib.optional (builtins.pathExists (hostDir name + "/files")) (hostDir name + "/files")
        ++ lib.optional (uciFiles != { }) (
          pkgs.runCommand "${name}-uci" { } (
            lib.concatMapStrings (file: ''
              install -Dm644 ${
                pkgs.writeText "uci-${lib.removeSuffix ".nix" file}" (
                  uci.toUci (import (hostDir name + "/uci/${file}"))
                )
              } $out/etc/config/${lib.removeSuffix ".nix" file}
            '') (builtins.attrNames uciFiles)
          )
        )
        ++ lib.optional (hasSecrets name) (
          builtins.path {
            path = /. + "${secretsDir}/${name}";
            name = "${name}-secrets";
          }
        );
      authorizedKeys = lib.concatMap (u: keys.${u}) (cfg.sshKeys or [ ]);
    in
    ib.lib.build (
      removeAttrs dev [ "arch" ]
      // {
        packages = lib.unique (cfg.packages or [ ]);
        disabledServices = cfg.disabledServices or [ ];
        extraImageName = name;
        # The Nix sandbox has no uid 0: chown fails with EINVAL, which fakeroot does not ignore.
        FAKEROOTDONTTRYCHOWN = "1";
        files = pkgs.runCommand "${name}-files" { } (
          ''
            mkdir -p $out
          ''
          + lib.concatMapStrings (src: "cp -rT --no-preserve=mode ${src} $out\n") sources
          + lib.optionalString (authorizedKeys != [ ]) ''
            mkdir -p $out/etc/dropbear
            printf '%s\n' ${lib.escapeShellArgs authorizedKeys} > $out/etc/dropbear/authorized_keys
          ''
        );
      }
      // lib.optionalAttrs (cfg ? rootFsPartSize) { inherit (cfg) rootFsPartSize; }
    );

  app = pkgs: name: cfg: {
    type = "app";
    meta.description = "Build the ${name} OpenWrt image (--build), check it on the router (--dry-run) or flash it (--deploy)";
    program = lib.getExe (
      pkgs.writeShellApplication {
        inherit name;
        # Remote commands such as "sha256sum $fw" are built locally on purpose.
        excludeShellChecks = [ "SC2029" ];
        runtimeInputs = with pkgs; [
          git
          jq
          openssh
          sops
        ];
        text = ''
          usage() {
            cat <<EOF
          Usage: nix run .#${name} -- [--build | --dry-run | --deploy] [nix build args...]

            --build    ${lib.optionalString (hasSecrets name) "decrypt the secrets and "}build the image into ./result (default)
            --dry-run  build, copy to the router and check sha256 and sysupgrade -T, without flashing
            --deploy   like --dry-run, then ask and run sysupgrade keeping settings

          Router: ${cfg.deployHost or "none (set deployHost in hosts/${name}/config.nix)"}

          The build first uses the locked nix-openwrt-imagebuilder. If downloads.openwrt.org has
          changed an index since its last hash update, it refreshes this device's hashes in a local
          clone of the locked revision (\$OPENWRT_IMAGEBUILDER_DIR/${name}, default
          ~/.cache/openwrt-imagebuilder/${name}) and retries.
          Passing --override-input openwrt-imagebuilder yourself disables that fallback.
          EOF
          }

          mode=build
          nix_args=()
          for arg in "$@"; do
            case "$arg" in
              --build) mode=build ;;
              --dry-run) mode=dry-run ;;
              --deploy) mode=deploy ;;
              -h | --help) usage; exit 0 ;;
              *) nix_args+=("$arg") ;;
            esac
          done

          host=${lib.escapeShellArg (cfg.deployHost or "")}
          if [ "$mode" != build ] && [ -z "$host" ]; then
            echo "Set deployHost in hosts/${name}/config.nix to use --$mode." >&2
            exit 1
          fi

          flake="''${FLAKE:-.}"
          if [ ! -f "$flake/hosts/${name}/config.nix" ]; then
            echo "Run this from the dotfiles.nix root or set FLAKE to it." >&2
            exit 1
          fi
          umask 077
          tmp=$(mktemp -d "''${XDG_RUNTIME_DIR:-/tmp}/${name}.XXXXXX")
          trap 'rm -rf "$tmp"' EXIT
          src="$flake/hosts/${name}/secrets"
          if [ -d "$src" ]; then
            if [ -z "''${SOPS_AGE_KEY_FILE:-}" ] && [ -r /etc/sops/age/keys.txt ]; then
              export SOPS_AGE_KEY_FILE=/etc/sops/age/keys.txt
            fi
            while IFS= read -r -d "" file; do
              out="$tmp/secrets/${name}/''${file#"$src"/}"
              mkdir -p "$(dirname "$out")"
              sops --decrypt --input-type binary --output-type binary "$file" > "$out"
            done < <(find "$src" -type f -print0)
          fi
          export OPENWRT_SECRETS_DIR="$tmp/secrets"

          build() {
            nix build --impure -L "$flake#${name}" "$@" 2>&1 | tee "$tmp/build.log"
          }

          if ! build "''${nix_args[@]}"; then
            if [[ " ''${nix_args[*]} " == *" openwrt-imagebuilder "* ]] ||
              ! grep -q 'hash mismatch in fixed-output derivation' "$tmp/build.log"; then
              exit 1
            fi
            attr() { nix eval --impure --raw "$flake#${name}.config.$1"; }
            release=$(attr release)
            target=$(attr target)/$(attr variant)
            locked=$(nix flake metadata --json "$flake" | jq -c '.locks.nodes["openwrt-imagebuilder"].locked')
            rev=$(jq -r .rev <<<"$locked")
            url=$(jq -r 'if .type == "github" then "https://github.com/\(.owner)/\(.repo)" else .url end' <<<"$locked")
            ib="''${OPENWRT_IMAGEBUILDER_DIR:-''${XDG_CACHE_HOME:-$HOME/.cache}/openwrt-imagebuilder}/${name}"
            echo "Stale upstream hashes; refreshing $release $target at ''${rev:0:7} in $ib" >&2
            [ -d "$ib/.git" ] || git init --quiet "$ib"
            git -C "$ib" fetch --quiet --depth 1 "$url" "$rev"
            git -C "$ib" reset --quiet --hard FETCH_HEAD
            git -C "$ib" clean --quiet -fd cache
            # release2nix skips package feed files that are newer than the release directory.
            touch "$ib/cache/$release"
            (cd "$ib" && nix run .#release2nix -- -Q "$release" "$target")
            # git+file ignores .git, so unchanged hashes keep the cached build.
            build --override-input openwrt-imagebuilder "git+file://$ib" "''${nix_args[@]}"
          fi

          if [ "$mode" = build ]; then
            echo "The image is in the Nix store; remove it with nix store delete after flashing." >&2
            exit 0
          fi

          image=$(echo result/*-squashfs-sysupgrade.bin)
          [ -f "$image" ] || { echo "No sysupgrade image in ./result" >&2; exit 1; }
          sum=$(sha256sum "$image" | cut -d" " -f1)
          # Unique per run so parallel runs cannot remove each other's upload.
          fw="/tmp/${name}-''${sum:0:12}-$$.bin"
          on_router() { ssh "$host" "$@"; }
          echo "Copying $(basename "$image") to $host:$fw" >&2
          on_router "cat > $fw" < "$image"
          remote=$(on_router "sha256sum $fw" | cut -d" " -f1)
          if [ "$remote" != "$sum" ]; then
            echo "Checksum mismatch after copy ($remote != $sum)" >&2
            on_router "rm -f $fw"
            exit 1
          fi
          if ! on_router "sysupgrade -T $fw"; then
            echo "The router rejected the image" >&2
            on_router "rm -f $fw"
            exit 1
          fi
          echo "Router: $(ssh "$host" '. /etc/openwrt_release; echo "$DISTRIB_DESCRIPTION"')" >&2
          echo "Image:  $(basename "$image") sha256 $sum" >&2

          if [ "$mode" = dry-run ]; then
            on_router "rm -f $fw"
            echo "Dry run passed: the router accepts this image; nothing was flashed." >&2
            exit 0
          fi

          answer=""
          if [ -t 0 ]; then
            read -r -p "Flash it now, keeping settings? [y/N] " answer
          fi
          if [ "$answer" != y ] && [ "$answer" != Y ]; then
            echo "Not flashing; removed $fw from the router." >&2
            on_router "rm -f $fw"
            exit 1
          fi

          # The router drops this connection when it reboots.
          on_router "sysupgrade $fw" || true
          echo "Waiting for $host to come back..." >&2
          sleep 60
          for _ in $(seq 60); do
            if ssh -o ConnectTimeout=5 -o BatchMode=yes "$host" true 2>/dev/null; then
              ssh "$host" '. /etc/openwrt_release; echo "Up: $DISTRIB_DESCRIPTION"; uptime; echo "uci-defaults left: $(ls /etc/uci-defaults | wc -l)"'
              echo "The image is in the Nix store; remove it with nix store delete." >&2
              exit 0
            fi
            sleep 5
          done
          echo "$host did not come back within 6 minutes; check it on the console or LuCI." >&2
          exit 1
        '';
      }
    );
  };
in
{
  perSystem =
    system: pkgs: hosts:
    lib.optionalAttrs (system == "x86_64-linux") {
      packages = builtins.mapAttrs (image pkgs) (lib.filterAttrs (name: _: buildable name) hosts);
      apps = builtins.mapAttrs (app pkgs) hosts;
    };
}
