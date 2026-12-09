{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  uv,
  ...
}:

let
  version = "0.10.8";
  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      hash = "sha256-TQ73NClbkrCSkXiGL1SSJO+K2VH4fwP9rmmmWsiT2lY=";
    };
    aarch64-linux = {
      platform = "linux-arm64";
      hash = "sha256-4Fa7kIfee/zqd4/Omu0pxSfpo9nPqRc1aq+oZ/xlYMk=";
    };
    x86_64-darwin = {
      platform = "darwin-x64";
      hash = "sha256-DDKWEF9d6wCggZaFQ3mBKAcvns4KcRM/BqmWiJgdZY4=";
    };
    aarch64-darwin = {
      platform = "darwin-arm64";
      hash = "sha256-MJHHIPS7MrzGH1AUlvsI3ERwsarw4r/6PcMBbbI9Tlg=";
    };
  };
in
stdenvNoCC.mkDerivation {
  pname = "prime-agent";
  inherit version;

  src = fetchurl {
    url = "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v${version}/prime-agent-${version}-${
      sources.${stdenvNoCC.hostPlatform.system}.platform
    }.tar.gz";
    hash = sources.${stdenvNoCC.hostPlatform.system}.hash;
  };

  nativeBuildInputs = [ makeWrapper ];

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/prime-agent $out/bin
    cp -r . $out/share/prime-agent
    chmod +x $out/share/prime-agent/prime-agent
    makeWrapper $out/share/prime-agent/prime-agent $out/bin/prime-agent \
      --prefix PATH : ${lib.makeBinPath [ uv ]}
    runHook postInstall
  '';

  meta = {
    description = "Coding agent CLI with IPython-backed tools and session management";
    homepage = "https://github.com/PrimeIntellect-ai/prime-agent";
    changelog = "https://github.com/PrimeIntellect-ai/prime-agent/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "prime-agent";
    platforms = lib.platforms.darwin ++ lib.platforms.linux;
  };
}
