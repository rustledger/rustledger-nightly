# The newest nightly's prebuilt binaries: rledger, rledger-lsp and ag-rledger.
#
# `nightly` is ./nightly.json, which the Nightly workflow in
# rustledger/rustledger rewrites after every published nightly: the dated tag,
# the version the binaries report, and per Nix system the URL of the release
# archive and its hash (from the release's SHA256SUMS).
#
# Linux uses the musl archives (static, no interpreter or shared libraries, so
# they run on NixOS unpatched); macOS uses the apple-darwin archives, which
# link only system libraries (libSystem, libiconv).
{ lib
, stdenvNoCC
, fetchurl
, installShellFiles
, nightly
,
}:

let
  inherit (stdenvNoCC.hostPlatform) system;
  asset =
    nightly.assets.${system} or (throw "rustledger-nightly: no nightly build for ${system} (built for: ${lib.concatStringsSep ", " (builtins.attrNames nightly.assets)})");
in
stdenvNoCC.mkDerivation {
  pname = "rustledger-nightly";
  inherit (nightly) version;

  src = fetchurl { inherit (asset) url hash; };

  # The archive holds the three binaries at its top level.
  sourceRoot = ".";

  nativeBuildInputs = [ installShellFiles ];

  dontConfigure = true;
  dontBuild = true;
  # Installed byte for byte as published, so `gh attestation verify` accepts
  # the installed binaries too.
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 -t "$out/bin" rledger rledger-lsp ag-rledger
    runHook postInstall
  '';

  postInstall = lib.optionalString (stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform) ''
    installShellCompletion --cmd rledger \
      --bash <("$out/bin/rledger" completions bash) \
      --fish <("$out/bin/rledger" completions fish) \
      --zsh <("$out/bin/rledger" completions zsh)
  '';

  passthru = { inherit (nightly) tag sha; };

  meta = {
    description = "Nightly build of rustledger, a pure Rust implementation of Beancount (prebuilt)";
    longDescription = ''
      Unsupported snapshot of rustledger's main branch (${nightly.tag}, commit
      ${nightly.sha}): rledger, rledger-lsp and ag-rledger. Use a release
      for anything that matters.
    '';
    homepage = "https://github.com/rustledger/rustledger";
    changelog = "https://github.com/rustledger/rustledger-nightly/releases/tag/${nightly.tag}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames nightly.assets;
    mainProgram = "rledger";
  };
}
