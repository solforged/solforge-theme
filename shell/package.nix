{
  lib,
  stdenvNoCC,
  makeWrapper,
  bash,
  coreutils,
  dconf,
  ddcutil,
  file,
  findutils,
  gawk,
  git,
  gnugrep,
  gnused,
  grim,
  hyprpicker,
  hyprsunset,
  jq,
  quickshell,
  slurp,
  tesseract,
  wf-recorder,
  wl-clipboard,
}:

let
  tools = lib.makeBinPath [
    coreutils
    dconf
    ddcutil
    file
    findutils
    gawk
    git
    gnugrep
    gnused
    grim
    hyprpicker
    hyprsunset
    jq
    slurp
    # Every language it knows would be 40 times the size.
    (tesseract.override { enableLanguages = [ "eng" ]; })
    wf-recorder
    wl-clipboard
  ];
in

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

  # systemctl, systemd-inhibit, hyprctl, uwsm, wpctl, ip, tailscale, nvidia-smi, nh,
  # notify-send, xdg-open, and the terminal come from the running system on purpose: they must match it.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/solforge-shell"
    cp -r . "$out/share/solforge-shell"
    patchShebangs "$out/share/solforge-shell"
    makeWrapper ${lib.getExe quickshell} "$out/bin/solforge-shell" \
      --add-flags "-p $out/share/solforge-shell" \
      --prefix PATH : ${tools}
    # For greetd; see greeter.qml.
    makeWrapper ${lib.getExe quickshell} "$out/bin/solforge-greeter" \
      --add-flags "-p $out/share/solforge-shell/greeter.qml"
    # For keys bound while another shell runs.
    makeWrapper "$out/share/solforge-shell/capture.sh" "$out/bin/solforge-capture" \
      --prefix PATH : ${tools}
    runHook postInstall
  '';

  meta = {
    description = "Quiet desktop shell for Hyprland on NixOS, drawn as an annotated plate";
    mainProgram = "solforge-shell";
    platforms = lib.platforms.linux;
  };
}
