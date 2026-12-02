{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  programs = {
    command-not-found.enable = !pkgs.stdenv.hostPlatform.isDarwin;
    nix-index = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      enable = true;
      package =
        inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-with-small-db;
    };
  };
}
