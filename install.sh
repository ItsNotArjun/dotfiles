#!/usr/bin/env bash
# install.sh — symlink (or copy) the config files in home/ into place.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_ROOT="$REPO/home"

DEST="${HOME}"
MODE="link"
DRY=0
CHECK_DEPS=1

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Links every file under home/ into your home directory (symlinks by default),
backing up anything it replaces to <dest>/.dotfiles-backup/<timestamp>/.

Options:
  --copy        copy files instead of symlinking them
  --dest DIR    install into DIR instead of $HOME (handy for testing)
  --dry-run     show what would happen, change nothing
  --no-deps     skip the dependency check
  -h, --help    show this help

Required commands : niri  noctalia  kitty  rofi
Optional commands : swayidle (lock on sleep), wl-paste + cliphist (clipboard),
                    fastfetch, btop, wl-screenrec (record.sh default)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --copy) MODE="copy" ;;
    --dest)
      DEST="${2:-}"
      [ -n "$DEST" ] || { echo "--dest needs a directory" >&2; exit 2; }
      shift
      ;;
    --dry-run) DRY=1 ;;
    --no-deps) CHECK_DEPS=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }

# --- 1. dependency check ------------------------------------------------------
if [ "$CHECK_DEPS" = 1 ]; then
  REQUIRED=(niri noctalia kitty rofi)
  OPTIONAL=(swayidle wl-paste cliphist fastfetch btop wl-screenrec)
  missing=()
  for cmd in "${REQUIRED[@]}"; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    echo "Missing required commands: ${missing[*]}" >&2
    echo "Install them first (see README -> Prerequisites), then re-run this script." >&2
    exit 1
  fi
  for cmd in "${OPTIONAL[@]}"; do
    command -v "$cmd" >/dev/null 2>&1 || say "note: optional command not installed: $cmd"
  done
fi

# --- 2. install files ---------------------------------------------------------
[ -d "$SRC_ROOT" ] || { echo "home/ tree not found next to install.sh" >&2; exit 1; }

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$DEST/.dotfiles-backup/$STAMP"
did_backup=0

install_one() {
  local rel="$1" src="$SRC_ROOT/$1" dest="$DEST/$1"

  # Files containing {{HOME}} are rendered as real files with your home path
  # substituted (Noctalia's config.toml has absolute wallpaper paths).
  if grep -qF '{{HOME}}' "$src"; then
    local tmp esc
    tmp="$(mktemp)"
    esc="${DEST//&/\\&}"
    esc="${esc//|/\\|}"
    sed "s|{{HOME}}|$esc|g" "$src" > "$tmp"

    if [ -f "$dest" ] && [ ! -L "$dest" ] && cmp -s "$tmp" "$dest"; then
      rm -f "$tmp"
      say "ok        $rel"
      return 0
    fi

    if [ -d "$dest" ] && [ ! -L "$dest" ]; then
      rm -f "$tmp"
      echo "Cannot install $rel: $dest is a directory." >&2
      exit 1
    fi

    if [ -e "$dest" ] || [ -L "$dest" ]; then
      if [ "$DRY" = 1 ]; then
        printf '  [dry-run] backup %s -> %s\n' "$rel" "$BACKUP/$rel"
      else
        mkdir -p "$BACKUP/$(dirname "$rel")"
        cp -a "$dest" "$BACKUP/$rel"
        did_backup=1
        say "backup    $rel -> $BACKUP/$rel"
      fi
    fi

    if [ "$DRY" = 1 ]; then
      printf '  [dry-run] render %s ({{HOME}} -> %s)\n' "$rel" "$DEST"
      rm -f "$tmp"
      return 0
    fi

    mkdir -p "$DEST/$(dirname "$rel")"
    rm -f "$dest"
    cp "$tmp" "$dest"
    rm -f "$tmp"
    say "rendered  $rel"
    return 0
  fi

  if [ "$MODE" = "link" ] && [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
    say "ok        $rel"
    return 0
  fi

  if [ -d "$dest" ] && [ ! -L "$dest" ]; then
    echo "Cannot install $rel: $dest is a directory." >&2
    exit 1
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if [ "$DRY" = 1 ]; then
      printf '  [dry-run] backup %s -> %s\n' "$rel" "$BACKUP/$rel"
    else
      mkdir -p "$BACKUP/$(dirname "$rel")"
      cp -a "$dest" "$BACKUP/$rel"
      did_backup=1
      say "backup    $rel -> $BACKUP/$rel"
    fi
  fi

  if [ "$DRY" = 1 ]; then
    if [ "$MODE" = "link" ]; then
      printf '  [dry-run] link %s\n' "$rel"
    else
      printf '  [dry-run] copy %s\n' "$rel"
    fi
    return 0
  fi

  mkdir -p "$DEST/$(dirname "$rel")"
  rm -f "$dest"
  if [ "$MODE" = "link" ]; then
    ln -s "$src" "$dest"
    say "linked    $rel"
  else
    cp "$src" "$dest"
    say "copied    $rel"
  fi
  case "$rel" in
    .local/bin/*) chmod 755 "$dest" ;;
  esac
}

while IFS= read -r -d '' rel; do
  rel="${rel#./}"
  install_one "$rel"
done < <(cd "$SRC_ROOT" && find . -type f -print0 | sort -z)

# --- 3. placeholder for niri's include ----------------------------------------
# config.kdl ends with `include "noctalia.kdl"`; Noctalia writes that file on
# first run, but niri needs it to exist before that.
NOCTALIA_KDL="$DEST/.config/niri/noctalia.kdl"
if [ ! -e "$NOCTALIA_KDL" ]; then
  if [ "$DRY" = 1 ]; then
    printf '  [dry-run] create placeholder .config/niri/noctalia.kdl\n'
  else
    printf '// Placeholder. Noctalia regenerates this file on first run.\n' > "$NOCTALIA_KDL"
    say "created   .config/niri/noctalia.kdl (placeholder)"
  fi
fi

# --- 4. systemd user units (only for a real install into $HOME) ---------------
REAL_DEST="$(cd "$DEST" 2>/dev/null && pwd || true)"
if [ "$DRY" = 0 ] && [ "$REAL_DEST" = "$HOME" ] && command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload 2>/dev/null || true
  for unit in swayidle.service dotfiles-sync.timer; do
    [ -f "$DEST/.config/systemd/user/$unit" ] || continue
    if systemctl --user enable "$unit" >/dev/null 2>&1; then
      say "enabled   $unit (systemd --user)"
    else
      say "note: enable it yourself: systemctl --user enable $unit"
    fi
  done
  if [ -f "$DEST/.config/systemd/user/dotfiles-sync.timer" ] && ! systemctl --user is-active --quiet dotfiles-sync.timer; then
    if systemctl --user start dotfiles-sync.timer 2>/dev/null; then
      say "started   dotfiles-sync.timer"
    else
      say "note: start the timer yourself: systemctl --user start dotfiles-sync.timer"
    fi
  fi
fi

# --- 5. done ------------------------------------------------------------------
say ""
say "Done."
if [ "$did_backup" = 1 ]; then
  say "Backup of replaced files: $BACKUP"
fi
cat <<'EOF'
Next:
  - restart niri (or log out and back in) to pick up the new config
  - Noctalia regenerates niri/noctalia.kdl, the kitty theme, GTK CSS and the
    btop theme on first run; those are intentionally not tracked in this repo
EOF
