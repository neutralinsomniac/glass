{
  description = "glass — pure x86_64 assembly terminal emulator (X11 wire protocol, no libc)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # glass.asm does `%include "../glyph/glyph.asm"` to pull in the
    # in-binary TTF rasterizer. Pinned here so `nix flake update` is
    # the one knob that bumps it.
    glyph = {
      url = "github:isene/glyph";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, glyph }:
    let
      system = "x86_64-linux";
      version = "0.3.31";

      overlay = final: prev: {
        glass = final.callPackage ./nix/glass.nix {
          src = self;
          glyphSrc = glyph;
          inherit version;
        };
      };

      pkgs = import nixpkgs {
        inherit system;
        overlays = [ overlay ];
      };
    in
    {
      packages.${system} = {
        inherit (pkgs) glass;
        default = pkgs.glass;
      };

      apps.${system}.default = {
        type = "app";
        program = "${pkgs.glass}/bin/glass";
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = [
          pkgs.nasm
          pkgs.binutils
          pkgs.imagemagick
          pkgs.noto-fonts-color-emoji
        ];
      };

      overlays.default = overlay;
    };
}
