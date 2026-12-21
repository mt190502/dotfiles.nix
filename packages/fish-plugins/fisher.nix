{ pkgs, ... }:

pkgs.fetchFromGitHub {
  owner = "jorgebucaran";
  repo = "fisher";
  rev = "5.0.0";
  sha256 = "sha256-PWiQ61cdAPidp06FTGm4UgihKWzr+byRpA0nmj9wCFM=";
}
