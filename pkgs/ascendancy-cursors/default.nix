{
  lib,
  stdenv,
  librsvg,
  xcursorgen,
  src,
}:
stdenv.mkDerivation {
  pname = "ascendancy-cursors";
  version = "0.1.0";

  inherit src;

  nativeBuildInputs = [
    librsvg
    xcursorgen
  ];

  # Replace inkscape with librsvg's rsvg-convert so we don't pull inkscape into
  # the build closure.
  postPatch = ''
    substituteInPlace build.sh \
      --replace-fail 'type "inkscape"' 'type "rsvg-convert"' \
      --replace-fail 'inkscape must be installed' 'rsvg-convert must be installed' \
      --replace-fail 'inkscape $RAWSVG -i $BASENAME -d 90 --export-filename' 'rsvg-convert --export-id="$BASENAME" -z 1 "$RAWSVG" -o' \
      --replace-fail 'inkscape $RAWSVG -i $BASENAME -d 180 --export-filename' 'rsvg-convert --export-id="$BASENAME" -z 2 "$RAWSVG" -o' \
      --replace-fail 'inkscape $RAWSVG -i progress-$i -d 90 --export-filename' 'rsvg-convert --export-id="progress-$i" -z 1 "$RAWSVG" -o' \
      --replace-fail 'inkscape $RAWSVG -i progress-$i -d 180 --export-filename' 'rsvg-convert --export-id="progress-$i" -z 2 "$RAWSVG" -o' \
      --replace-fail 'inkscape $RAWSVG -i wait-$i -d 90 --export-filename' 'rsvg-convert --export-id="wait-$i" -z 1 "$RAWSVG" -o' \
      --replace-fail 'inkscape $RAWSVG -i wait-$i -d 180 --export-filename' 'rsvg-convert --export-id="wait-$i" -z 2 "$RAWSVG" -o'
    substituteInPlace src/cursorList \
      --replace-fail 'n-resize size-size_ver' 'n-resize size_ver'
  '';

  buildPhase = ''
    runHook preBuild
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
