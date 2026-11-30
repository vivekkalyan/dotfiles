{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeBinaryWrapper,
  stdenv,
}:

let
  version = "2.8.1";
  sources = {
    aarch64-darwin = {
      url = "https://code.kimi.com/kimi-code/binaries/${version}/kimi-code-darwin-arm64";
      sha256 = "3615f959e5fa46df1a46cedbe2be8628809a2977ca2c5ce1c0115fe40585e768";
    };
    x86_64-linux = {
      url = "https://code.kimi.com/kimi-code/binaries/${version}/kimi-code-linux-x64";
      sha256 = "88a9a7788fa4a6d6959b253de118446ec55ce9f106093a318a61bd369d242ad4";
    };
  };
  source =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "Unsupported Kimi Code binary platform: ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "kimi-code";
  inherit version;

  src = fetchurl source;
  sourceRoot = ".";
  dontUnpack = true;
  # Stripping the binary corrupts its embedded Bun runtime on Linux.
  dontStrip = true;
  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall

    install -Dm755 "$src" "$out/bin/kimi"

    runHook postInstall
  '';

  meta = {
    description = "Kimi Code command-line coding agent";
    homepage = "https://www.kimi.com/code/";
    license = lib.licenses.unfree;
    mainProgram = "kimi";
    platforms = builtins.attrNames sources;
  };
}
