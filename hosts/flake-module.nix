{
  config,
  inputs,
  lib,
  ...
}:

let
  keys = import ../users/keys.nix;
  inherit (config) sharing;
  repo =
    name: arch:
    import inputs.${name} {
      system = arch;
      config.allowUnfree = true;
    };

  getConfigsByPlatform =
    platform:
    let
      entries = builtins.readDir ./.;
      dirs = lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists ./${name}/config.nix
      ) entries;
      hostConfigs = lib.mapAttrs (name: _: import ./${name}/config.nix) dirs;
    in
    lib.filterAttrs (_: cfg: cfg.platform == platform) hostConfigs;

  defaultHomeModules = [
    "direnv"
    "preferences"
    "scripts"
    "sops"
  ];
  defaultNixosModules = [
    "resolved"
    "sops"
    "statenotifier"
    "tailscale"
  ];
  defaultNixosProfiles = [
    "base"
  ];

  buildLinuxConfig =
    nixosSystem: name: cfg:
    let
      pkgs = repo "nixpkgs" cfg.arch;
      pkgs-unstable = repo "nixpkgs-unstable" cfg.arch;
      userConfigs = map (u: lib.attrByPath [ u "nixos" ] { } sharing.users) cfg.users;
      userKeyConfigs = map (u: {
        users.users.${u}.openssh.authorizedKeys.keys = keys.all or [ ];
      }) cfg.users;
      profileConfigs = map (p: sharing.profiles.nixos.${p} or { }) (
        (cfg.profiles or [ ]) ++ defaultNixosProfiles
      );
      moduleConfigs = map (m: inputs.self.nixosModules.${m} or { }) (
        lib.unique ((cfg.modules or [ ]) ++ defaultNixosModules)
      );
      homeModules = map (m: inputs.self.homeModules.${m} or { }) defaultHomeModules;
      hostConfig = {
        nix.settings = cfg.nixSettings or { };
        system.stateVersion = cfg.stateVersion;
        users.mutableUsers = false;
      };
      isAvf = cfg.platform == "avf";
    in
    nixosSystem {
      inherit pkgs;
      specialArgs = {
        inherit inputs pkgs-unstable sharing;
        flakeName = name;
        system = cfg.arch;
      };
      modules = [
        inputs.home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            sharedModules = homeModules;
            extraSpecialArgs = {
              hostPlatform = cfg.platform;
            };
          };
        }
        ./${name}
      ]
      ++ lib.optional (!isAvf) inputs.disko.nixosModules.disko
      ++ lib.optional isAvf inputs.nixos-avf.nixosModules.avf
      ++ moduleConfigs
      ++ profileConfigs
      ++ userConfigs
      ++ userKeyConfigs
      ++ [
        hostConfig
        cfg.extraConfig
      ];
    };

  buildDarwinConfig =
    name: cfg:
    let
      pkgs = repo "nixpkgs" cfg.arch;
      pkgs-unstable = repo "nixpkgs-unstable" cfg.arch;
      userConfigs = map (u: lib.attrByPath [ u "darwin" ] { } sharing.users) cfg.users;
      userKeyConfigs = map (u: {
        users.users.${u}.openssh.authorizedKeys.keys = keys.all or [ ];
      }) cfg.users;
      profileConfigs = map (p: sharing.profiles.darwin.${p} or { }) cfg.profiles;
      moduleConfigs = map (m: inputs.self.darwinModules.${m} or { }) cfg.modules;
      homeModules = map (m: inputs.self.homeModules.${m} or { }) defaultHomeModules;
      hostConfig = {
        nix.settings = cfg.nixSettings or { };
        system = {
          inherit (cfg) primaryUser stateVersion;
        };
      };
    in
    inputs.nix-darwin.lib.darwinSystem {
      inherit pkgs;
      specialArgs = {
        inherit inputs pkgs-unstable sharing;
        flakeName = name;
        system = cfg.arch;
      };
      modules = [
        inputs.home-manager.darwinModules.default
        inputs.nix-index-database.darwinModules.nix-index
        {
          home-manager = {
            sharedModules = homeModules;
            extraSpecialArgs = {
              hostPlatform = cfg.platform;
            };
          };
        }
        ./${name}
      ]
      ++ moduleConfigs
      ++ profileConfigs
      ++ userConfigs
      ++ userKeyConfigs
      ++ [
        hostConfig
        cfg.extraConfig
      ];
    };

  buildHomeConfig =
    name: cfg:
    let
      pkgs = repo "nixpkgs" cfg.arch;
      pkgs-unstable = repo "nixpkgs-unstable" cfg.arch;
      userConfig = lib.attrByPath [ cfg.user "home" ] { } sharing.users;
      profileConfigs = map (p: sharing.profiles.home.${p} or { }) cfg.profiles;
      moduleConfigs = map (m: inputs.self.homeModules.${m} or { }) (cfg.modules ++ defaultHomeModules);
      hostConfig = {
        home.stateVersion = cfg.stateVersion;
      };
    in
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = {
        inherit inputs pkgs-unstable sharing;
        flakeName = name;
        hostPlatform = cfg.platform;
        system = cfg.arch;
      };
      modules =
        moduleConfigs
        ++ profileConfigs
        ++ [
          ./${name}
          userConfig
          hostConfig
          cfg.extraConfig
        ];
    };

  openwrtSecretsDir = builtins.getEnv "OPENWRT_SECRETS_DIR";
  buildOpenwrtImage =
    pkgs: name: cfg:
    inputs.openwrt-imagebuilder.lib.build (
      (inputs.openwrt-imagebuilder.lib.profiles { inherit pkgs; }).identifyProfile cfg.profile
      // {
        packages = cfg.packages or [ ];
        disabledServices = cfg.disabledServices or [ ];
        extraImageName = name;
        FAKEROOTDONTTRYCHOWN = "1";
        files = pkgs.runCommand "${name}-files" { } ''
          mkdir -p $out/etc/dropbear
          ${lib.concatMapStrings (src: "cp -rT --no-preserve=mode ${src} $out\n") (
            map (p: inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.${p}) (cfg.extraFiles or [ ])
            ++ [ ./${name}/files ]
            ++ lib.optional (builtins.pathExists ./${name}/uci) (
              pkgs.runCommand "${name}-uci" { } (
                lib.concatMapStrings (file: ''
                  install -Dm644 ${
                    pkgs.writeText "uci-${lib.removeSuffix ".nix" file}" (
                      (import ../lib/uci.nix { inherit lib; }).toUci (import ./${name}/uci/${file})
                    )
                  } $out/etc/config/${lib.removeSuffix ".nix" file}
                '') (builtins.attrNames (builtins.readDir ./${name}/uci))
              )
            )
            ++ [
              (builtins.path {
                path = /. + "${openwrtSecretsDir}/${name}";
                name = "${name}-secrets";
              })
            ]
          )}
          printf '%s\n' ${
            lib.escapeShellArgs (lib.concatMap (u: keys.${u}) (cfg.sshKeys or [ ]))
          } > $out/etc/dropbear/authorized_keys
        '';
      }
    );

  buildOpenwrtApp = pkgs: name: cfg: {
    type = "app";
    meta.description = "Build the ${name} OpenWrt image (--build), check it on the router (--dry-run) or flash it (--deploy)";
    program = lib.getExe (
      pkgs.writeShellApplication {
        inherit name;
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

            --build    decrypt the secrets and build the image into ./result (default)
            --dry-run  build, copy to ${cfg.deployHost} and check sha256 and sysupgrade -T, without flashing
            --deploy   like --dry-run, then ask and run sysupgrade keeping settings

          The build first uses the locked nix-openwrt-imagebuilder. If downloads.openwrt.org has
          changed an index since its last hash update, it refreshes this device's hashes in a local
          clone (\$OPENWRT_IMAGEBUILDER_DIR, default ~/.cache/nix-openwrt-imagebuilder) and retries.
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

          flake="''${FLAKE:-.}"
          src="$flake/hosts/${name}/secrets"
          if [ ! -d "$src" ]; then
            echo "Run this from the dotfiles.nix root or set FLAKE to it." >&2
            exit 1
          fi
          if [ -z "''${SOPS_AGE_KEY_FILE:-}" ] && [ -r /etc/sops/age/keys.txt ]; then
            export SOPS_AGE_KEY_FILE=/etc/sops/age/keys.txt
          fi
          umask 077
          tmp=$(mktemp -d "''${XDG_RUNTIME_DIR:-/tmp}/${name}-secrets.XXXXXX")
          trap 'rm -rf "$tmp"' EXIT
          while IFS= read -r -d "" file; do
            out="$tmp/${name}/''${file#"$src"/}"
            mkdir -p "$(dirname "$out")"
            sops --decrypt --input-type binary --output-type binary "$file" > "$out"
          done < <(find "$src" -type f -print0)
          build() {
            OPENWRT_SECRETS_DIR="$tmp" nix build --impure -L "$flake#${name}" "$@" 2>&1 | tee "$tmp/build.log"
          }

          if ! build "''${nix_args[@]}"; then
            if [[ " ''${nix_args[*]} " == *" openwrt-imagebuilder "* ]] ||
              ! grep -q 'hash mismatch in fixed-output derivation' "$tmp/build.log"; then
              exit 1
            fi
            attr() { OPENWRT_SECRETS_DIR="$tmp" nix eval --impure --raw "$flake#${name}.config.$1"; }
            release=$(attr release)
            target=$(attr target)/$(attr variant)
            ib="''${OPENWRT_IMAGEBUILDER_DIR:-''${XDG_CACHE_HOME:-$HOME/.cache}/nix-openwrt-imagebuilder}"
            rev=$(nix flake metadata --json "$flake" | jq -r '.locks.nodes["openwrt-imagebuilder"].locked.rev')
            echo "Stale upstream hashes; refreshing $release $target at ''${rev:0:7} in $ib" >&2
            [ -d "$ib/.git" ] || git init --quiet "$ib"
            git -C "$ib" fetch --quiet --depth 1 https://github.com/astro/nix-openwrt-imagebuilder "$rev"
            git -C "$ib" reset --quiet --hard FETCH_HEAD
            git -C "$ib" clean --quiet -fd cache
            touch "$ib/cache/$release"
            (cd "$ib" && nix run .#release2nix -- -Q "$release" "$target")
            build --override-input openwrt-imagebuilder "git+file://$ib" "''${nix_args[@]}"
          fi

          if [ "$mode" = build ]; then
            echo "The image and its secrets are in the Nix store; remove them with nix store delete after flashing." >&2
            exit 0
          fi

          host=${lib.escapeShellArg cfg.deployHost}
          image=$(echo result/*-squashfs-sysupgrade.bin)
          [ -f "$image" ] || { echo "No sysupgrade image in ./result" >&2; exit 1; }
          sum=$(sha256sum "$image" | cut -d" " -f1)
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

          on_router "sysupgrade $fw" || true
          echo "Waiting for $host to come back..." >&2
          sleep 60
          for _ in $(seq 60); do
            if ssh -o ConnectTimeout=5 -o BatchMode=yes "$host" true 2>/dev/null; then
              ssh "$host" '. /etc/openwrt_release; echo "Up: $DISTRIB_DESCRIPTION"; uptime; echo "uci-defaults left: $(ls /etc/uci-defaults | wc -l)"'
              echo "The image and its secrets are in the Nix store; remove them with nix store delete." >&2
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
    { system, ... }:
    {
      apps = lib.optionalAttrs (system == "x86_64-linux") (
        builtins.mapAttrs (buildOpenwrtApp (repo "nixpkgs" system)) (getConfigsByPlatform "openwrt")
      );
      packages = lib.optionalAttrs (system == "x86_64-linux" && openwrtSecretsDir != "") (
        builtins.mapAttrs (buildOpenwrtImage (repo "nixpkgs" system)) (getConfigsByPlatform "openwrt")
      );
    };
  flake = {
    nixosConfigurations =
      (builtins.mapAttrs (buildLinuxConfig inputs.nixpkgs.lib.nixosSystem) (getConfigsByPlatform "nixos"))
      // (builtins.mapAttrs (buildLinuxConfig inputs.nixos-raspberrypi.lib.nixosSystem) (
        getConfigsByPlatform "rpi"
      ))
      // (builtins.mapAttrs (buildLinuxConfig inputs.nixpkgs.lib.nixosSystem) (
        getConfigsByPlatform "avf"
      ));
    darwinConfigurations = builtins.mapAttrs buildDarwinConfig (getConfigsByPlatform "darwin");
    homeConfigurations = builtins.mapAttrs buildHomeConfig (getConfigsByPlatform "home");
  };
}
