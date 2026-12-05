# rustledger nightly builds

Builds of [rustledger](https://github.com/rustledger/rustledger) from `main`,
published most nights by its
[Nightly workflow](https://github.com/rustledger/rustledger/actions/workflows/nightly.yml).
This repository holds only these releases; the source, issues and real
releases live in [rustledger/rustledger](https://github.com/rustledger/rustledger).

> [!WARNING]
> Nightlies are unsupported snapshots of `main`. They may be broken, and
> anything they add may change before a release. Use a
> [release](https://github.com/rustledger/rustledger/releases) for anything
> that matters. Report problems in
> [rustledger/rustledger](https://github.com/rustledger/rustledger/issues),
> naming the nightly (`rledger --version`).

## What a nightly is

- Built exactly as a release is: every platform, PGO, the glibc 2.28 floor,
  the same release workflow.
- Tagged `nightly-YYYY-MM-DD` (a second build the same day: `.2`, `.3`, ...).
  The newest 14 are kept; older ones are deleted.
- Published only when `main` has changed since the last nightly and its
  required checks passed.
- Reports itself: `rledger --version` prints
  `rledger <version>-nightly.<YYYYMMDD>+<commit>`, for example
  `rledger 0.24.0-nightly.20261205+5634d81ce2`.
- The release notes list the commits since the previous nightly.

## Download

Asset names are the same every night, so these URLs always serve the newest
nightly:

```
https://github.com/rustledger/rustledger-nightly/releases/latest/download/<asset>
```

| Platform | Asset |
|----------|-------|
| Linux x86_64 (glibc 2.28+) | `rustledger-nightly-x86_64-unknown-linux-gnu.tar.gz` |
| Linux x86_64 (static, musl) | `rustledger-nightly-x86_64-unknown-linux-musl.tar.gz` |
| Linux ARM64 (glibc 2.28+) | `rustledger-nightly-aarch64-unknown-linux-gnu.tar.gz` |
| Linux ARM64 (static, musl) | `rustledger-nightly-aarch64-unknown-linux-musl.tar.gz` |
| macOS Apple Silicon | `rustledger-nightly-aarch64-apple-darwin.tar.gz` |
| macOS Intel | `rustledger-nightly-x86_64-apple-darwin.tar.gz` |
| Windows x86_64 | `rustledger-nightly-x86_64-pc-windows-msvc.zip` |
| Windows ARM64 | `rustledger-nightly-aarch64-pc-windows-msvc.zip` |
| WebAssembly package | `rustledger-wasm-nightly.tar.gz` |
| FFI component (WASI Preview 2) | `rustledger-ffi-component-nightly.wasm` |
| VS Code extension | `rustledger-vscode.vsix` |
| SBOM (CycloneDX) | `rustledger-nightly.cdx.json` |
| Checksums | `SHA256SUMS` |

Each archive holds `rledger`, `rledger-lsp` and `ag-rledger`.

```bash
base=https://github.com/rustledger/rustledger-nightly/releases/latest/download
curl -LO "$base/rustledger-nightly-x86_64-unknown-linux-gnu.tar.gz"
curl -LO "$base/SHA256SUMS"
sha256sum -c SHA256SUMS --ignore-missing
tar -xzf rustledger-nightly-x86_64-unknown-linux-gnu.tar.gz
./rledger --version
```

A specific night: replace `latest/download` with `download/nightly-YYYY-MM-DD`,
or use the GitHub CLI:

```bash
gh release download nightly-2026-12-05 -R rustledger/rustledger-nightly -p '*x86_64-unknown-linux-gnu.tar.gz'
```

## Nix

This repository is a Nix flake of the newest nightly's prebuilt binaries
(`rledger`, `rledger-lsp`, `ag-rledger`, with shell completions), for
`x86_64-linux`, `aarch64-linux` (the static musl builds, which run on NixOS
unpatched), `x86_64-darwin` and `aarch64-darwin`:

```bash
nix run github:rustledger/rustledger-nightly -- --version
nix run github:rustledger/rustledger-nightly#rledger-lsp -- --version
nix profile install github:rustledger/rustledger-nightly
```

Or add the overlay, which provides `pkgs.rustledger-nightly`:

```nix
# flake.nix
inputs.rustledger-nightly.url = "github:rustledger/rustledger-nightly";

# a NixOS or home-manager module
{ inputs, pkgs, ... }: {
  nixpkgs.overlays = [ inputs.rustledger-nightly.overlays.default ];
  environment.systemPackages = [ pkgs.rustledger-nightly ];
}
```

The flake tracks the newest nightly: after each one is published, the
workflow commits `nightly.json` here, naming the night's dated tag and each
archive's hash (from `SHA256SUMS`), so `nix flake update` moves you to the
newest build. To stay on one night, pin a commit of this repository:
`github:rustledger/rustledger-nightly/<commit>`. A pinned night only
downloads while its release is among the newest 14 kept here (once it has
been fetched, it stays in your Nix store).

To build from source instead, use the main repository's flake:
`nix run github:rustledger/rustledger`.

## Verify

`SHA256SUMS` covers every asset (above). Every asset, and every binary inside
the archives, also has a signed
[build provenance attestation](https://docs.github.com/en/actions/security-guides/using-artifact-attestations-to-establish-provenance-for-builds)
made by the workflow in **rustledger/rustledger** that built it, so verify
against that repository, not this one:

```bash
gh attestation verify rustledger-nightly-x86_64-unknown-linux-gnu.tar.gz --repo rustledger/rustledger
gh attestation verify rledger --repo rustledger/rustledger   # an extracted binary works too
```

To verify offline, download the release's `rustledger-nightly.sigstore.json`
and add `--bundle rustledger-nightly.sigstore.json`.

Nightlies are published here only: never to crates.io, npm, Homebrew, Scoop,
winget, COPR, AUR, Open VSX or Docker.
