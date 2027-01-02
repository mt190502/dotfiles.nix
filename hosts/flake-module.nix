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
      loadConfig =
        name:
        let
          cfg = import ./${name}/config.nix;
        in
        if builtins.isFunction cfg then cfg { inherit inputs; } else cfg;
      hostConfigs = lib.mapAttrs (name: _: loadConfig name) dirs;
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

in
{
  perSystem =
    { system, ... }:
    (import ../lib/openwrt.nix {
      inherit inputs lib keys;
      hostsDir = ./.;
    }).perSystem
      system
      (repo "nixpkgs" system)
      (getConfigsByPlatform "openwrt");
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
