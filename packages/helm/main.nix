{
  callPackage,
  kubernetes-helm,
  wrapHelm,
  ...
}:
wrapHelm kubernetes-helm {
  plugins = [
    (callPackage ./diff.nix { })
    (callPackage ./secrets.nix { })
  ];
}
