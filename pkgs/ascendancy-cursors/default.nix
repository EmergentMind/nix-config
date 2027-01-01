{
  lib,
  stdenv,
  gawk,
  librsvg,
  xcursorgen,
  src,
}:
stdenv.mkDerivation {
  pname = "ascendancy-cursors";
  version = "0.1.0";

  inherit src;

  nativeBuildInputs = [
    gawk
    librsvg
    xcursorgen
  ];

  # Replace Inkscape with librsvg's rsvg-convert so we don't pull inkscape into
  # every isAutoStyled host's build closure.
  #
  # Previous rsvg-convert attempts produced blank PNGs because the cursor IDs
  # (e.g. `default`, `progress-01`) live on hidden `<rect>` slice markers in
  # the `webslicer-layer` group (`display:none`), not on the artwork groups.
  # Inkscape's `-i <id>` exports the bounding box of that rect across all
  # visible layers, whereas `rsvg-convert --export-id=<id>` renders only the
  # hidden rect itself. Here we rewrite the root `<svg>` viewBox to each
  # slice rect's coordinates and render the visible layers at 1x and 2x.
  buildPhase = ''
    runHook preBuild

    RAWSVG="src/cursors.svg"
    INDEX="src/index.theme"
    ALIASES="src/cursorList"
    DIR1X="build/x1"
    DIR2X="build/x2"
    OUTPUT="$(grep --only-matching --perl-regex '(?<=Name=).*$' "$INDEX")"
    OUTPUT="''${OUTPUT// /_}"

    mkdir -p "$DIR1X" "$DIR2X" "$OUTPUT/cursors"

    # Extract (id, x, y, width, height) for every slice <rect> in webslicer-layer
    awk '
      /id="webslicer-layer"/{flag=1}
      flag && /<\/g>/{flag=0}
      flag {
        if (/<rect/) { rec=1; id=""; x=""; y=""; w=""; h="" }
        if (rec && /id="[^"]*"/ && id=="") { match($0,/id="[^"]*"/); id=substr($0,RSTART+4,RLENGTH-5) }
        if (rec && /x="[^"]*"/) { match($0,/x="[^"]*"/); x=substr($0,RSTART+3,RLENGTH-4) }
        if (rec && /y="[^"]*"/) { match($0,/y="[^"]*"/); y=substr($0,RSTART+3,RLENGTH-4) }
        if (rec && /width="[^"]*"/) { match($0,/width="[^"]*"/); w=substr($0,RSTART+7,RLENGTH-8) }
        if (rec && /height="[^"]*"/) { match($0,/height="[^"]*"/); h=substr($0,RSTART+8,RLENGTH-9) }
        if (rec && /\/>|<desc/) {
          if (id != "" && x != "" && y != "" && w != "" && h != "") {
            print id, x, y, w, h
          }
          rec=0
        }
      }
    ' "$RAWSVG" > "$TMPDIR/slices.txt"

    if [ ! -s "$TMPDIR/slices.txt" ]; then
      echo "FAIL: no slice rects found in webslicer-layer" >&2
      exit 1
    fi

    while read -r id x y w h; do
      # Rewrite only the root <svg> element's width/height and add a viewBox
      awk -v x="$x" -v y="$y" -v w="$w" -v h="$h" '
        /<svg([[:space:]]|$)/ && !done_svg { in_svg=1 }
        in_svg {
          sub(/width="[^"]*"/, "width=\"" w "\"")
          sub(/height="[^"]*"/, "height=\"" h "\"")
          if (/>/) {
            sub(/>/, " viewBox=\"" x " " y " " w " " h "\">")
            in_svg=0
            done_svg=1
          }
        }
        { print }
      ' "$RAWSVG" > "$TMPDIR/slice.svg"

      w1=$(awk -v v="$w" 'BEGIN{printf "%d", v + 0.5}')
      h1=$(awk -v v="$h" 'BEGIN{printf "%d", v + 0.5}')
      w2=$(awk -v v="$w" 'BEGIN{printf "%d", v * 2 + 0.5}')
      h2=$(awk -v v="$h" 'BEGIN{printf "%d", v * 2 + 0.5}')

      rsvg-convert -w "$w1" -h "$h1" "$TMPDIR/slice.svg" -o "$DIR1X/$id.png"
      rsvg-convert -w "$w2" -h "$h2" "$TMPDIR/slice.svg" -o "$DIR2X/$id.png"
    done < "$TMPDIR/slices.txt"

    for CUR in src/config/*.cursor; do
      BASENAME="$(basename "$CUR" .cursor)"
      xcursorgen -p build "$CUR" "$OUTPUT/cursors/$BASENAME"
    done

    while read -r FROM TO; do
      [ -z "$FROM" ] && continue
      if [ -e "$OUTPUT/cursors/$FROM" ]; then
        continue
      fi
      ln -s "$TO" "$OUTPUT/cursors/$FROM"
    done < "$ALIASES"

    cp "$INDEX" "$OUTPUT/index.theme"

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
