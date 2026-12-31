#!/bin/sh
set -eu

here="$(cd "$(dirname "$0")" && pwd -P)"
config_file="${REX_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rex/init.lua}"
config="$(dirname "$config_file")"
appdir="${APPDIR:-$HOME/Applications}"
bindir="${PREFIX:-$HOME/.local}/bin"
cli="$bindir/rexweb"

if [ -x "$cli" ]; then
  if "$cli" links status 2>/dev/null | grep -q '^On'; then
    echo "putting your previous default browser back (macOS asks you to confirm)"
    "$cli" links off || echo "warning: couldn't restore your default browser. Choose one in System Settings > Desktop & Dock." >&2
  fi
  if command -v rex >/dev/null 2>&1; then
    "$cli" ls --json 2>/dev/null | jq -r '.panels[].id' 2>/dev/null | while read -r id; do
      rex block close "$id" >/dev/null 2>&1 || true
    done
  fi
fi

make -C "$here" uninstall APPDIR="$appdir" PREFIX="$(dirname "$bindir")" >/dev/null

# Take the require line out of init.lua, and put it back if that breaks the file
# (a setup{...} call that spans several lines, for example).
pattern="require[[:space:]]*\(?[\"']rexweb[\"']"
removed=1
if grep -Eqs "$pattern" "$config_file"; then
  cp "$config_file" "$config_file.before-rexweb-uninstall"
  sed -i '' -E "/$pattern/d" "$config_file"
  if rex config check "$config_file" >/dev/null 2>&1 || ! rex config check --help >/dev/null 2>&1; then
    rm -f "$config_file.before-rexweb-uninstall"
    rm -rf "$config/rexweb"
  else
    mv "$config_file.before-rexweb-uninstall" "$config_file"
    removed=0
    echo "warning: removing the rexweb lines made $config_file invalid, so they're still there." >&2
    echo "Delete the require(\"rexweb\") call yourself, then run: rex config reload" >&2
  fi
else
  rm -rf "$config/rexweb"
fi
[ "$removed" = 0 ] || rex config reload >/dev/null 2>&1 || true

if [ "${1:-}" = "--purge" ]; then
  rm -rf "$HOME/.rexweb" "$HOME/Library/WebKit/dev.coey.rexweb" "$HOME/Library/Caches/dev.coey.rexweb" \
    "$HOME/Library/HTTPStorages/dev.coey.rexweb" "$HOME/Library/Saved Application State/dev.coey.rexweb.savedState"
  rm -f "$config_file.before-rexweb"
  echo "removed rexweb, its settings, and its cookies and site data"
else
  echo "removed rexweb. Its settings, cookies, and site data are still in ~/.rexweb and ~/Library."
  echo "Run ./uninstall.sh --purge to delete them too."
fi
