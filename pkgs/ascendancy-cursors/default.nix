{
  lib,
  stdenv,
  fontconfig,
  inkscape,
  xcursorgen,
  src,
}:
stdenv.mkDerivation {
  pname = "ascendancy-cursors";
  version = "0.1.0";

  inherit src;

  nativeBuildInputs = [
    inkscape
    xcursorgen
  ];

  buildPhase = ''
    runHook preBuild
    export HOME="$TMPDIR"
    export FONTCONFIG_FILE="${fontconfig.out}/etc/fonts/fonts.conf"
    patchShebangs build.sh
    ./build.sh
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/icons/Ascendancy
    cp -r Ascendancy/* $out/share/icons/Ascendancy/
    runHook postInstall
  '';

  meta = with lib; {
    description = "Ascendancy cursor theme";
    license = licenses.gpl3Plus;
    platforms = platforms.linux;
  };
}
