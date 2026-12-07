{
  description = "Ardia browser, tracking upstream stable and nightly Linux releases";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = {
        ardia-stable = pkgs.callPackage ./package.nix { channel = "stable"; };
        ardia-nightly = pkgs.callPackage ./package.nix { channel = "nightly"; };
        ardia = self.packages.${system}.ardia-stable;
        default = self.packages.${system}.ardia;
      };

      checks.${system} = {
        inherit (self.packages.${system}) ardia-stable ardia-nightly;
      };

      overlays.default = final: _prev: {
        ardia-stable = final.callPackage ./package.nix { channel = "stable"; };
        ardia-nightly = final.callPackage ./package.nix { channel = "nightly"; };
        ardia = final.ardia-stable;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
