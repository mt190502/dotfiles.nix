{ pkgs, ... }:
pkgs.minikube.overrideAttrs (old: {
  postInstall = (old.postInstall or "") + "rm $out/bin/kubectl";
})
