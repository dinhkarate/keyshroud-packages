{
  description = "keyshroud: let AI coding agents use your secrets without ever seeing them";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        keyshroud = pkgs.callPackage ./nix/package.nix { };
        default = keyshroud;
      });
      apps = forAll (pkgs: rec {
        keyshroud = { type = "app"; program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.keyshroud}/bin/keyshroud"; };
        default = keyshroud;
      });
      overlays.default = final: prev: { keyshroud = final.callPackage ./nix/package.nix { }; };
    };
}
