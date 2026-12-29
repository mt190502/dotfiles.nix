## ------------------------------------------------------------------------------------ ##
#  Development Tools Bundle                                                              #
## ------------------------------------------------------------------------------------ ##
{
  config,
  lib,
  pkgs,
  ...
}:

{
  ########################################
  #
  ## General Packages
  #
  ########################################
  home = {
    packages =
      with pkgs;
      [
        age
        binwalk
        dig
        delta
        devenv
        gnumake
        gping
        hyperfine
        iftop
        inetutils
        iperf
        jq
        just
        mongodb-tools
        mongosh
        netcat
        nix-inspect
        nixd
        nixfmt
        nmap
        onefetch
        postgresql_18
        shellcheck
        sops
        testssl
        yq-go
      ]
      ++ lib.optionals (lib.hasSuffix "linux" pkgs.stdenv.hostPlatform.system) [
        siege
        strace
        traceroute
      ];

    sessionVariables = {
      GOPATH = "$HOME/.go";
    };
  };

  ########################################
  #
  ## devenv
  #
  ########################################
  # devenv's own auto-activation: entering a project trusted once with
  # `devenv allow` starts its shell, leaving the directory exits it.
  programs.fish.interactiveShellInit = lib.mkIf config.programs.fish.enable ''
    ${lib.getExe pkgs.devenv} hook fish | source
  '';
}
