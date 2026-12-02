#!/usr/bin/env bash
#
# void-mango-rice installer
#
# Copies this rice into $HOME, backing up anything it would replace.
# Safe to re-run: every path it installs is tracked, so the second run
# overwrites its own files instead of backing them up again.
#
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/void-mango-rice"
MANIFEST="$STATE_DIR/managed.txt"
BACKUP_DIR="$HOME/.rice-backup-$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
INSTALL_PKGS=0
FORCE=0
UNINSTALL=0

if [ -t 1 ]; then
    C_RESET=$'\033[0m'; C_GREEN=$'\033[1;32m'; C_YELLOW=$'\033[1;33m'; C_RED=$'\033[1;31m'; C_DIM=$'\033[2m'
else
    C_RESET=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_DIM=""
fi

log()  { printf '%s==>%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%swarn:%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()  { printf '%serror:%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --packages   Install the Void packages listed in packages.txt (needs sudo).
  --dry-run    Show what would happen, change nothing.
  --force      Overwrite existing files without making a backup.
  --uninstall  Remove every path this script installed (backups are kept).
  -h, --help   Show this help.

Examples:
  ./install.sh --packages     # first install on a fresh Void box
  ./install.sh                # just refresh the configs
  ./install.sh --dry-run      # preview
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --packages)  INSTALL_PKGS=1 ;;
        --dry-run)   DRY_RUN=1 ;;
        --force)     FORCE=1 ;;
        --uninstall) UNINSTALL=1 ;;
        -h|--help)   usage; exit 0 ;;
        *)           die "unknown option: $1 (try --help)" ;;
    esac
    shift
done

[ -d "$REPO_DIR/config" ] || die "cannot find config/ next to this script"

if [ "$(id -u)" -eq 0 ] && [ "$INSTALL_PKGS" -eq 0 ]; then
    warn "running as root: files will be installed under $HOME (${HOME:-/root})"
fi

is_managed() {
    [ -f "$MANIFEST" ] && grep -Fxq -- "$1" "$MANIFEST" 2>/dev/null
}

mark_managed() {
    [ "$DRY_RUN" -eq 1 ] && return 0
    mkdir -p -- "$STATE_DIR"
    is_managed "$1" || printf '%s\n' "$1" >> "$MANIFEST"
}

backup_path() {
    local dst="$1" rel target
    [ -e "$dst" ] || [ -L "$dst" ] || return 0
    rel="${dst#"$HOME"/}"
    target="$BACKUP_DIR/$rel"
    if [ "$DRY_RUN" -eq 1 ]; then
        log "would back up $dst"
        return 0
    fi
    mkdir -p -- "$(dirname -- "$target")"
    mv -- "$dst" "$target"
    log "backed up $dst -> $target"
}

substitute_home() {
    local root="$1" home_esc f
    home_esc=$(printf '%s' "$HOME" | sed 's/[&|\\]/\\&/g')
    while IFS= read -r -d '' f; do
        if grep -Iq . -- "$f" 2>/dev/null && grep -q '@HOME@' -- "$f" 2>/dev/null; then
            sed -i "s|@HOME@|$home_esc|g" -- "$f"
        fi
    done < <(find "$root" -type f -print0)
}

install_path() {
    local src="$1" dst="$2" tmp payload

    [ -e "$src" ] || die "missing in repo: ${src#"$REPO_DIR"/}"

    # Stage a copy with @HOME@ already expanded. Comparing against this means
    # an unchanged re-run does nothing, while local edits still get backed up.
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/void-rice.XXXXXX")"
    payload="$tmp/payload"
    cp -a -- "$src" "$payload"
    substitute_home "$payload"

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        if [ -d "$payload" ] && [ -d "$dst" ] \
           && diff -r -q --exclude=.rice-managed -- "$payload" "$dst" >/dev/null 2>&1; then
            rm -rf -- "$tmp"
            mark_managed "$dst"
            log "up to date: $dst"
            return 0
        fi
        if [ -f "$payload" ] && [ -f "$dst" ] && cmp -s -- "$payload" "$dst"; then
            rm -rf -- "$tmp"
            mark_managed "$dst"
            log "up to date: $dst"
            return 0
        fi
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        rm -rf -- "$tmp"
        log "would install ${src#"$REPO_DIR"/} -> $dst"
        return 0
    fi

    if [ -e "$dst" ] || [ -L "$dst" ]; then
        if [ "$FORCE" -eq 1 ]; then
            rm -rf -- "$dst"
        else
            backup_path "$dst"
        fi
    fi

    mkdir -p -- "$(dirname -- "$dst")"
    cp -a -- "$payload" "$dst"
    rm -rf -- "$tmp"
    mark_managed "$dst"
    log "installed ${src#"$REPO_DIR"/} -> $dst"
}

uninstall_all() {
    if [ ! -f "$MANIFEST" ]; then
        warn "nothing to uninstall (no manifest at $MANIFEST)"
        return 0
    fi
    while IFS= read -r dst; do
        [ -n "$dst" ] || continue
        case "$dst" in
            "$HOME"/*) ;;
            *) warn "skipping path outside \$HOME: $dst"; continue ;;
        esac
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            if [ "$DRY_RUN" -eq 1 ]; then
                log "would remove $dst"
            else
                rm -rf -- "$dst"
                log "removed $dst"
            fi
        fi
    done < "$MANIFEST"
    [ "$DRY_RUN" -eq 1 ] || rm -f -- "$MANIFEST"
    log "uninstall complete (backups are kept in ~/.rice-backup-*)"
}

install_packages() {
    command -v xbps-install >/dev/null 2>&1 || die "xbps-install not found (is this Void Linux?)"

    local -a pkgs=()
    while IFS= read -r line; do
        line="${line%%#*}"
        line="$(printf '%s' "$line" | tr -d '[:space:]')"
        [ -n "$line" ] && pkgs+=("$line")
    done < "$REPO_DIR/packages.txt"

    [ "${#pkgs[@]}" -gt 0 ] || die "packages.txt has no packages"

    if [ "$DRY_RUN" -eq 1 ]; then
        log "would run: xbps-install -Sy ${pkgs[*]}"
        return 0
    fi

    if [ "$(id -u)" -eq 0 ]; then
        log "installing ${#pkgs[@]} packages"
        xbps-install -Sy "${pkgs[@]}"
    else
        command -v sudo >/dev/null 2>&1 || die "need root or sudo to install packages"
        log "installing ${#pkgs[@]} packages (sudo)"
        sudo xbps-install -Sy "${pkgs[@]}"
    fi
}

check_optional() {
    local missing=() c
    for c in mango noctalia fuzzel alacritty cava btop brightnessctl notify-send; do
        command -v "$c" >/dev/null 2>&1 || missing+=("$c")
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        warn "missing commands: ${missing[*]}"
        warn "run './install.sh --packages' or install them with xbps-install"
    fi
}

# ---------------------------------------------------------------------------
if [ "$UNINSTALL" -eq 1 ]; then
    uninstall_all
    exit 0
fi

log "repo:   $REPO_DIR"
log "config: $CONFIG_HOME"
[ "$DRY_RUN" -eq 1 ] && warn "dry run: nothing will be changed"

if [ "$INSTALL_PKGS" -eq 1 ]; then
    install_packages
fi

install_path "$REPO_DIR/config/mango"      "$CONFIG_HOME/mango"
install_path "$REPO_DIR/config/alacritty"  "$CONFIG_HOME/alacritty"
install_path "$REPO_DIR/config/cava"       "$CONFIG_HOME/cava"
install_path "$REPO_DIR/config/btop"       "$CONFIG_HOME/btop"
install_path "$REPO_DIR/config/fuzzel"     "$CONFIG_HOME/fuzzel"

install_path "$REPO_DIR/localstate/noctalia/settings.toml" \
             "$HOME/.local/state/noctalia/settings.toml"

install_path "$REPO_DIR/pictures/Ned/Ned-Forest-4K.png" \
             "$HOME/Pictures/Ned/Ned-Forest-4K.png"
install_path "$REPO_DIR/pictures/Ned/Boba-Fett.png" \
             "$HOME/Pictures/Ned/Boba-Fett.png"

if [ "$DRY_RUN" -eq 0 ]; then
    chmod +x -- "$CONFIG_HOME/mango/scripts/hotkeys.sh" \
                "$CONFIG_HOME/mango/scripts/autostart.sh"

    bash -n -- "$CONFIG_HOME/mango/scripts/hotkeys.sh"
    sh   -n -- "$CONFIG_HOME/mango/scripts/autostart.sh"

    if command -v fuzzel >/dev/null 2>&1; then
        if ! fuzzel --check-config --config "$CONFIG_HOME/fuzzel/fuzzel.ini"; then
            die "fuzzel config is invalid: $CONFIG_HOME/fuzzel/fuzzel.ini"
        fi
        log "fuzzel config: ok"
    fi

    check_optional
fi

backup_note=""
if [ -d "$BACKUP_DIR" ]; then
    backup_note=$'\n'"  Backups: ${C_DIM}${BACKUP_DIR}${C_RESET}"
fi

cat <<EOF

${C_GREEN}Done.${C_RESET}
  Re-login (or reboot) so mango picks up the new config.${backup_note}

Optional extras (not in the Void repos):
  mplug          auto-started by scripts/autostart.sh when present
  firefox        bound to Super+B in config.conf
  gif-launcher   the GIF overlay rules in config.conf are harmless without it
  cpupower       power keybinds need:  %wheel ALL=(ALL) NOPASSWD: /usr/bin/cpupower

EOF
