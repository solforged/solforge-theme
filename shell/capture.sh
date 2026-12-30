#!/usr/bin/env bash
# What is on the screen, as a picture, text, a color, or a video.
#   capture.sh region|screen|text|color
#   capture.sh record region|screen|sound [OUTPUT]
# Pictures are saved and copied, text and colors are copied. `record` prints "recording"
# once it runs and stops on SIGTERM. CAPTURE_SHEET, CAPTURE_LINE, CAPTURE_FONT, and
# CAPTURE_CODEC adjust it.
set -euo pipefail

# A drag, or a click for the window under the pointer. Escape cancels everything.
pick() {
  local shown
  shown=$(hyprctl monitors -j | jq -c '[.[] | .activeWorkspace.id, .specialWorkspace.id]')
  hyprctl clients -j |
    jq -r --argjson shown "$shown" '.[] | select(.mapped and (.workspace.id | IN($shown[])))
      | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' |
    slurp -d -w 1 -F "${CAPTURE_FONT:-monospace}" -b "${CAPTURE_SHEET:-#000000}99" \
      -c "${CAPTURE_LINE:-#ffffff}" -B '#00000000' -s '#00000000' || exit 0
}

# In a scope of its own, because the copy lasts only as long as wl-copy runs.
copy() {
  uwsm app -- wl-copy "$@"
}

# Transient, so it does not stay in the list: the result is saved or copied anyway.
#   say WHAT TITLE TEXT [notify-send options...]
say() {
  notify-send --app-name="$1" --transient --hint=boolean:x-solforge-capture:true "${@:4}" "$2" "$3"
}

# A click on the notice opens the file.
#   saved WHAT TITLE FILE [notify-send options...]
saved() {
  local answer
  answer=$(say "$1" "$2" "$(basename "$3")" --action=default=Open "${@:4}") || return 0
  if [ "$answer" = default ]; then uwsm app -- xdg-open "$3"; fi
}

stamp=$(date +%Y-%m-%d_%H-%M-%S)
what=${1-}
case $what in
  region | screen)
    area=()
    if [ "$what" = region ]; then
      geometry=$(pick)
      [ -n "$geometry" ] || exit 0
      area=(-g "$geometry")
    fi
    file=$HOME/Pictures/screenshots/screenshot-$stamp.png
    mkdir -p "$(dirname "$file")"
    grim "${area[@]}" "$file"
    copy --type image/png < "$file"
    saved screenshot "Saved and copied" "$file" --hint="string:x-solforge-picture:$file"
    ;;

  text)
    geometry=$(pick)
    [ -n "$geometry" ] || exit 0
    text=$(grim -g "$geometry" - | tesseract - - 2> /dev/null)
    if [ -z "${text//[[:space:]]/}" ]; then
      say "screen text" "No text found" ""
      exit 0
    fi
    printf %s "$text" | copy
    say "screen text" "Copied" "$text"
    ;;

  color)
    color=$(hyprpicker --format=hex) || exit 0
    [ -n "$color" ] || exit 0
    printf %s "$color" | copy
    say color "Copied" "$color"
    ;;

  record)
    area=()
    if [ "${2-}" = region ]; then
      geometry=$(pick)
      [ -n "$geometry" ] || exit 0
      area=(-g "$geometry")
    elif [ -n "${3-}" ]; then
      area=(-o "$3")
    fi
    if [ "${2-}" = sound ]; then
      # What the speakers play, not the microphone.
      sink=$(wpctl inspect @DEFAULT_AUDIO_SINK@ | sed -n 's/^.*node\.name = "\(.*\)"$/\1/p')
      area+=("--audio=$sink.monitor")
    fi
    file=$HOME/Videos/recordings/recording-$stamp.mp4
    mkdir -p "$(dirname "$file")"
    # yuv420p plays everywhere.
    wf-recorder "${area[@]}" -r 60 -c "${CAPTURE_CODEC:-libx264}" -x yuv420p -f "$file" >&2 &
    recorder=$!
    # Only once: a second signal would cut the end of the file off.
    trap 'trap "" INT TERM; kill -INT "$recorder" 2> /dev/null' INT TERM
    echo recording
    # The signal ends the first wait, but not the recorder.
    while kill -0 "$recorder" 2> /dev/null; do wait "$recorder" || true; done
    if [ -s "$file" ]; then
      # In the background, so the recording is over before the notice is.
      saved recording "Saved" "$file" > /dev/null 2>&1 &
    else
      notify-send --app-name=recording --urgency=critical "Recording failed" "journalctl --user -u solforge-shell"
      exit 1
    fi
    ;;

  *)
    echo "usage: capture.sh region|screen|text|color|record region|screen|sound [OUTPUT]" >&2
    exit 2
    ;;
esac
