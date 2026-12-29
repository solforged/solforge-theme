{
  lib,
  stdenvNoCC,
  makeWrapper,
  bash,
  coreutils,
  dconf,
  gawk,
  git,
  quickshell,
}:

stdenvNoCC.mkDerivation {
  pname = "solforge-shell";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.fileFilter (
      file: file.hasExt "qml" || file.hasExt "sh" || file.hasExt "json"
    ) ./.;
  };

  nativeBuildInputs = [ makeWrapper ];
  buildInputs = [ bash ];
  dontBuild = true;

  # systemctl, tailscale, nvidia-smi, nh, and the terminal come from the running
  # system on purpose: they must match it, and all of them are optional.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/solforge-shell"
    cp -r . "$out/share/solforge-shell"
    patchShebangs "$out/share/solforge-shell"
    makeWrapper ${lib.getExe quickshell} "$out/bin/solforge-shell" \
      --add-flags "-p $out/share/solforge-shell" \
      --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          dconf
          gawk
          git
        ]
      }
    runHook postInstall
  '';

  meta = {
    description = "Quiet desktop shell for Hyprland on NixOS, drawn as an annotated plate";
    mainProgram = "solforge-shell";
    platforms = lib.platforms.linux;
  };
}
