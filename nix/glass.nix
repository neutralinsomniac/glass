{
  lib,
  stdenv,
  nasm,
  binutils,
  imagemagick,
  xdg-utils,
  noto-fonts-color-emoji,
  src,
  glyphSrc,
  version,
}:

stdenv.mkDerivation {
  pname = "glass";
  inherit src version;

  nativeBuildInputs = [ nasm binutils ];

  # glass.asm's %include uses a path relative to its own
  # directory (../glyph/glyph.asm). Stage the pinned glyph
  # source as a sibling of the unpacked source root so the
  # include resolves.
  unpackPhase = ''
    runHook preUnpack
    cp -r ${src} glass
    chmod -R u+w glass
    cp -r ${glyphSrc} glyph
    chmod -R u+w glyph
    sourceRoot=glass
    runHook postUnpack
  '';

  # glass hardcodes a few absolute paths in the assembly source
  # (it has no libc/fontconfig to ask). Rewrite them to Nix store
  # paths before assembling so emoji rasterization, URL opening,
  # the bundled TTF, and the system emoji cache all resolve.
  postPatch = ''
    substituteInPlace glass.asm \
      --replace-fail '/usr/bin/convert' '${imagemagick}/bin/convert' \
      --replace-fail '/usr/bin/xdg-open' '${xdg-utils}/bin/xdg-open' \
      --replace-fail '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf' \
                     '${noto-fonts-color-emoji}/share/fonts/noto/NotoColorEmoji.ttf' \
      --replace-fail '/usr/local/share/glass/emoji' \
                     "$out/share/glass/emoji"
  '';

  dontConfigure = true;
  dontPatchELF = true;

  buildPhase = ''
    runHook preBuild
    nasm -f elf64 glass.asm -o glass.o
    ld glass.o -o glass
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 glass $out/bin/glass
    if [ -d cache ] && [ -n "$(ls cache 2>/dev/null | head -1)" ]; then
      install -d $out/share/glass/emoji
      install -m644 cache/*.rgba $out/share/glass/emoji/
    fi
    runHook postInstall
  '';

  meta = {
    description = "Pure x86_64 assembly terminal emulator speaking X11 wire protocol";
    homepage = "https://github.com/isene/glass";
    license = lib.licenses.unlicense;
    platforms = [ "x86_64-linux" ];
    mainProgram = "glass";
  };
}
