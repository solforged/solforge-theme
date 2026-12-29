#!/usr/bin/env bash
# List the plain settings in a config checkout, one per line, separated by tabs:
#   file  line  path.to.setting  value
# It reads tracked .nix and .lua files and trusts their indentation for nesting, so
# they need to be formatted. Values that take evaluating are left out, and so is the
# help text of declared options.
set -u

cd "${1:?usage: settings.sh CHECKOUT}" || exit
# shellcheck disable=SC2016 # The dollar signs are gawk's.
git ls-files -z -- '*.nix' '*.lua' | xargs -0r gawk '
  BEGIN {
    OFS = "\t"
    name = "([A-Za-z_][A-Za-z0-9_-]*|\"[^\"]*\")"
    setting = "^ *(local +)?" name "(\\." name ")* = "
    scalar = "^(\"[^\"]*\"|true|false|null|-?[0-9][0-9.]*|\\[[^][]*\\])"
  }
  FNR == 1 { depth = 0; text = 0; nix = FILENAME ~ /\.nix$/ }

  # Skip Nix multi-line strings, which hold other languages.
  nix {
    line = $0
    gsub(/\047\047[\047$\\]/, "", line)
    if (gsub(/\047\047/, "", line) % 2) {
      text = !text
      if (!text) next
    } else if (text) next
  }

  /^ *(#|--|$)/ { next }
  {
    match($0, /^ */)
    indent = RLENGTH
    while (depth && indents[depth] >= indent) depth--
  }
  match($0, setting) {
    key = substr($0, indent + 1, RLENGTH - indent - 3)
    sub(/^local +/, "", key)
    value = substr($0, RLENGTH + 1)
    sub(/^(lib\.)?mk(Default|Force) /, "", value)
    if (match(value, scalar) && substr(value, RLENGTH + 1) ~ /^[;,]? *((#|--).*)?$/) {
      path = ""
      for (i = 1; i <= depth; i++) path = path keys[i] "."
      if (path ~ /^options\./ && key == "description") next
      value = substr(value, 1, RLENGTH)
      gsub(/^"|"$/, "", value)
      print FILENAME, FNR, path key, value
    } else {
      indents[++depth] = indent
      keys[depth] = key
    }
  }
'
