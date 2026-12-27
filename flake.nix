{
  description = "A flake devShell of a variety of OpenSCAD models.";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = { self, nixpkgs }@inputs: let
    forAllSystems = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed;
    overlays = [];
    pkgsFor = system: import nixpkgs { inherit overlays system; };
    packages = (pkgs: let

    in [
      pkgs.openscad
    ]);
  in {

    devShells = forAllSystems (system: {
      default = (pkgsFor system).mkShell {
        buildInputs = (packages (pkgsFor system));
      };
    });
  };
}
