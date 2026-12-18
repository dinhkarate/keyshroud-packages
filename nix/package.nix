# keyshroud from its npm tarball. The package has no runtime dependencies, so nothing is
# fetched or built here: the files are unpacked and the CLI runs on nixpkgs' Node.js.
{ lib, stdenvNoCC, fetchurl, nodejs, makeWrapper }:
let
  source = lib.importJSON ./source.json;
in
stdenvNoCC.mkDerivation {
  pname = "keyshroud";
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  nativeBuildInputs = [ makeWrapper ];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/keyshroud $out/bin
    cp -r . $out/lib/keyshroud
    makeWrapper ${nodejs}/bin/node $out/bin/keyshroud --add-flags $out/lib/keyshroud/dist/cli.js
    runHook postInstall
  '';

  meta = {
    description = "Let AI coding agents use your secrets without ever seeing them";
    homepage = "https://keyshroud.dev";
    changelog = "https://github.com/dinhkarate/keyshroud/blob/main/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "keyshroud";
    platforms = lib.platforms.unix;
  };
}
