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

  postPatch = ''
    substituteInPlace build.sh \
      --replace-fail '--export-filename "$DIR1X/$BASENAME.png" > /dev/null' '--export-filename "$DIR1X/$BASENAME.png" > /dev/null 2>&1' \
      --replace-fail '--export-filename "$DIR2X/$BASENAME.png" > /dev/null' '--export-filename "$DIR2X/$BASENAME.png" > /dev/null 2>&1' \
      --replace-fail '--export-filename "$DIR1X/progress-$i.png" > /dev/null' '--export-filename "$DIR1X/progress-$i.png" > /dev/null 2>&1' \
      --replace-fail '--export-filename "$DIR2X/progress-$i.png" > /dev/null' '--export-filename "$DIR2X/progress-$i.png" > /dev/null 2>&1' \
      --replace-fail '--export-filename "$DIR1X/wait-$i.png" > /dev/null' '--export-filename "$DIR1X/wait-$i.png" > /dev/null 2>&1' \
      --replace-fail '--export-filename "$DIR2X/wait-$i.png" > /dev/null' '--export-filename "$DIR2X/wait-$i.png" > /dev/null 2>&1'
    substituteInPlace src/cursorList \
      --replace-fail 'n-resize size-size_ver' 'n-resize size_ver'
  '';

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
