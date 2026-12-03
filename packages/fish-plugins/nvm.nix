{ pkgs, ... }:

pkgs.fetchFromGitHub {
  owner = "jorgebucaran";
  repo = "nvm.fish";
  rev = "3.1.0";
  sha256 = "sha256-GTEkCm+OtxMS3zJI5gnFvvObkrpepq1349/LcEPQRDo=";
}
