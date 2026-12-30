#!/usr/bin/env bash
# The clipboard history: one file per entry, named after a hash of its content, so that
# copying the same thing again only moves it up. A file's date is when it was last copied.
#   clip.sh store            Keep standard input; run by wl-paste --watch
#   clip.sh list             hash, date, MIME type, and preview, separated by tabs
#   clip.sh copy HASH TYPE   Put an entry back on the clipboard
#   clip.sh drop HASH        Forget an entry
#   clip.sh clear            Forget all of them
set -u
umask 077

entries=100
days=14
largest=$((5 * 1024 * 1024))

dir=${XDG_CACHE_HOME:-$HOME/.cache}/solforge-shell/clipboard
mkdir -p "$dir" && cd "$dir" || exit

prune() {
  find . -maxdepth 1 -type f -mtime "+$((days - 1))" -delete
  # Names are hashes, so splitting on lines is safe.
  # shellcheck disable=SC2012
  ls -t | tail -n "+$((entries + 1))" | xargs -r rm -f --
}

case ${1-} in
  store)
    # Password managers mark what they copy as sensitive.
    if [ "${CLIPBOARD_STATE-}" != data ]; then exit 0; fi
    new=$(mktemp .new.XXXXXXXX) || exit
    trap 'rm -f -- "$new"' EXIT
    head -c "$((largest + 1))" >"$new"
    # Read the rest too, or the app that copied it sees an error.
    cat >/dev/null
    if [ "$(stat -c %s "$new")" -gt "$largest" ]; then exit 0; fi
    if ! grep -qa '[^[:space:]]' "$new"; then exit 0; fi
    hash=$(sha256sum "$new")
    mv -f -- "$new" "${hash%% *}"
    prune
    ;;
  list)
    prune
    mapfile -t names < <(ls -t)
    if [ "${#names[@]}" -eq 0 ]; then exit 0; fi
    # shellcheck disable=SC2016 # The dollar signs are gawk's.
    paste <(stat -c $'%n\t%Y' -- "${names[@]}") <(file --brief --mime-type -- "${names[@]}") | gawk '
      BEGIN { FS = OFS = "\t" }
      $3 ~ /^image\// {
        command = "file --brief " $1
        command | getline about
        close(command)
        match(about, /([0-9]+) ?x ?([0-9]+)/, size)
        print $1, $2, $3, "image" (size[1] ? " " size[1] " × " size[2] : "")
        next
      }
      {
        text = ""
        while (length(text) < 2000 && (getline line < $1) > 0) text = text " " line
        close($1)
        gsub(/[[:cntrl:][:space:]]+/, " ", text)
        sub(/^ /, "", text)
        print $1, $2, "text/plain", substr(text, 1, 2000)
      }'
    ;;
  copy) exec wl-copy --type "$3" <"$2" ;;
  drop) rm -f -- "$2" ;;
  clear) find . -maxdepth 1 -type f -delete ;;
  *)
    echo "usage: clip.sh store|list|copy HASH TYPE|drop HASH|clear" >&2
    exit 2
    ;;
esac
