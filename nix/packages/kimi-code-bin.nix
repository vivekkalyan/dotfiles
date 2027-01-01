{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeBinaryWrapper,
  stdenv,
}:

let
  version = "2.12.0";
  sources = {
    aarch64-darwin = {
      url = "https://code.kimi.com/kimi-code/binaries/${version}/kimi-code-darwin-arm64";
      sha256 = "91671eeb96fc967b845aa7b9b6ce5b4d152679fbbaba3b12fc7a84e6b15f5740";
    };
    x86_64-linux = {
      url = "https://code.kimi.com/kimi-code/binaries/${version}/kimi-code-linux-x64";
      sha256 = "0e835a435cf01a6c34b7f60f022801a9ca7bda5f139e45ed9dd281f916b1d56e";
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
