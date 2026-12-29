#!/usr/bin/env bash
# Print what NixOS knows about this machine as key=value lines, one per fact.
# A fact that cannot be read is left out. FACTS_ROOT points at a fake root in tests.
set -u

repo=${1:-}
root=${FACTS_ROOT:-}
profiles=$root/nix/var/nix/profiles
current=$root/run/current-system
booted=$root/run/booted-system

fact() { [[ -n $2 ]] && printf '%s=%s\n' "$1" "$2"; }

link=$(readlink "$profiles/system" 2>/dev/null)
if [[ $link =~ ^system-([0-9]+)-link$ ]]; then
  generation=${BASH_REMATCH[1]}
  fact generation "$generation"
  fact built "$(stat -c %Y "$profiles/$link" 2>/dev/null)"

  previous=
  for path in "$profiles"/system-*-link; do
    [[ $path =~ /system-([0-9]+)-link$ ]] || continue
    n=${BASH_REMATCH[1]}
    ((n < generation && n > ${previous:-0})) && previous=$n
  done
  fact previous "$previous"

  # Activated with `test`, or rolled back by hand: the next boot will not use it.
  [[ -e $current && $(readlink -f "$profiles/system") != "$(readlink -f "$current")" ]] && fact unsaved 1
fi

# The same three links NixOS's autoUpgrade compares before it reboots.
if [[ -e $booted && -e $current ]]; then
  restart=0
  for part in initrd kernel kernel-modules; do
    [[ $(readlink -f "$booted/$part") == "$(readlink -f "$current/$part")" ]] || restart=1
  done
  fact restart "$restart"
fi

version=$(cat "$current/nixos-version" 2>/dev/null)
[[ $version =~ \.(20[0-9]{6})\. ]] && fact packages "${BASH_REMATCH[1]}"
fact kernel "$(uname -r)"

revision=$("$current/sw/bin/nixos-version" --configuration-revision 2>/dev/null)
fact revision "$revision"

# --no-optional-locks: never get in the way of a commit happening in the checkout.
if [[ -n $repo ]] && git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
  # Untracked files are skipped because a flake build does not see them.
  fact edits "$(git --no-optional-locks -C "$repo" status --porcelain --untracked-files=no | wc -l)"
  [[ -n $revision ]] && fact commits "$(git -C "$repo" rev-list --count "${revision%-dirty}..HEAD" 2>/dev/null)"
fi

if command -v systemctl >/dev/null; then
  units=$(
    systemctl list-units --failed --plain --no-legend 2>/dev/null
    systemctl --user list-units --failed --plain --no-legend 2>/dev/null
  )
  fact failed "$(awk '{ printf "%s%s", sep, $1; sep = " " }' <<<"$units")"
fi

if command -v tailscale >/dev/null; then
  state=$(tailscale status --json --peers=false 2>/dev/null)
  [[ $state =~ \"BackendState\":\ *\"([A-Za-z]+)\" ]] && fact tailscale "${BASH_REMATCH[1]}"
fi

exit 0
