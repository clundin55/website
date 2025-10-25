{
  description = "Nix flake for development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            hugo
            jujutsu
            git
          ];

          shellHook = ''
            echo "Welcome to the website development environment!"
            echo "Hugo version: $(hugo version)"
          '';
        };
      }
    );
}
