{
  description = "rustledger nightly builds (prebuilt rledger, rledger-lsp, ag-rledger)";

  # Only for stdenv, fetchurl and installShellFiles: the binaries are prebuilt.
  # Updated rarely; the nightly change is ./nightly.json alone. A stable
  # release, not unstable: nixpkgs 26.11 drops x86_64-darwin, which 26.05
  # still evaluates. Moving past 26.05 means dropping x86_64-darwin from
  # the workflow that writes nightly.json.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      nightly = builtins.fromJSON (builtins.readFile ./nightly.json);
      systems = builtins.attrNames nightly.assets;
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      app = drv: name: {
        type = "app";
        program = "${drv}/bin/${name}";
        meta.description = "${name} ${nightly.version} (rustledger nightly)";
      };
    in
    {
      overlays.default = final: _prev: {
        rustledger-nightly = final.callPackage ./package.nix { inherit nightly; };
      };

      packages = forAllSystems (
        pkgs:
        let
          rledger = pkgs.callPackage ./package.nix { inherit nightly; };
        in
        {
          inherit rledger;
          default = rledger;
        }
      );

      apps = forAllSystems (
        pkgs:
        let
          drv = self.packages.${pkgs.stdenv.hostPlatform.system}.rledger;
        in
        {
          default = app drv "rledger";
          rledger = app drv "rledger";
          rledger-lsp = app drv "rledger-lsp";
          ag-rledger = app drv "ag-rledger";
        }
      );

      # Every binary runs and reports the version nightly.json names.
      checks = forAllSystems (
        pkgs:
        let
          drv = self.packages.${pkgs.stdenv.hostPlatform.system}.rledger;
        in
        {
          version = pkgs.runCommand "rustledger-nightly-version" { } ''
            for bin in rledger rledger-lsp; do
              got=$(${drv}/bin/$bin --version)
              [ "$got" = "$bin ${nightly.version}" ] || { echo "$bin --version: '$got', want '$bin ${nightly.version}'"; exit 1; }
            done
            grep -qF '"version":"${nightly.version}"' <(${drv}/bin/ag-rledger --version)
            test -s ${drv}/share/bash-completion/completions/rledger.bash
            touch $out
          '';
        }
      );
    };
}
