{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:
let
  targets = {
    x86_64-linux = {
      triple = "x86_64-unknown-linux-gnu";
      sha256 = "b7014a6ecfdf7ab9bfc93412be0e13b27850bb3900fe1dc3818d1cba953f67f4";
    };
    aarch64-linux = {
      triple = "aarch64-unknown-linux-gnu";
      sha256 = "bcbb24d5f321532d2812377dd41e94626b4f2aaf7d32483c80a4b8fb9c8f61f2";
    };
  };
  target = targets.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation rec {
  pname = "blaze";
  version = "0.20261222.2";

  src = fetchurl {
    url = "https://github.com/indexable-inc/blaze/releases/download/v${version}/blaze-v${version}-${target.triple}.tar.gz";
    inherit (target) sha256;
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 -t "$out/bin" blaze blaze-host-tool blaze-host-worker
    install -Dm644 -t "$out/bin" libblaze-host-parents.so libblaze-macro-host.so
    install -Dm644 -t "$out/share/licenses/blaze" LICENSE-APACHE LICENSE-MIT

    runHook postInstall
  '';

  meta = {
    description = "Incremental Rust build and test tool";
    homepage = "https://ix.dev/blaze";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "blaze";
    platforms = builtins.attrNames targets;
  };
}
