{ kubernetes-helmPlugins, ... }:
kubernetes-helmPlugins.helm-secrets.overrideAttrs (old: {
  postInstall = (old.postInstall or "") + ''
    for plugin in getter post-renderer; do
      install -m644 -D plugins/helm-secrets-$plugin/plugin.yaml $out/helm-secrets-$plugin/plugin.yaml
      ln -s ../helm-secrets/scripts $out/helm-secrets-$plugin/scripts
    done
  '';
})
