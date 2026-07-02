#!/usr/bin/env bash
# Switch between illogical-impulse (II) and Caelestia desktop configs.
set -euo pipefail

CAELESTIA_REPO="${CAELESTIA_REPO:-$HOME/Documents/gits/caelestia}"
BACKUP="${DESKTOP_BACKUP:-$HOME/.config.bak-caelestia-20260613}"
PROFILE_STORE="${DESKTOP_PROFILE_STORE:-$HOME/.local/share/desktop-profiles}"
STATE_FILE="${DESKTOP_STATE_FILE:-$HOME/.local/state/desktop-profile}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"

CAELESTIA_ITEMS=(hypr foot fish btop starship.toml fastfetch uwsm)
II_ITEMS=(hypr foot fish btop starship.toml)

CAELESTIA_PACKAGES=(caelestia-meta caelestia-shell caelestia-cli)
II_PACKAGES=(
    illogical-impulse-hyprland
    illogical-impulse-widgets
    illogical-impulse-toolkit
    illogical-impulse-python
    illogical-impulse-basic
)

usage() {
    cat <<EOF
Usage: switch-desktop <ii|caelestia|status> [--reload] [--packages]

  ii         Switch to illogical-impulse (qs -c ii)
  caelestia  Switch to Caelestia (caelestia shell)
  status     Show active profile, shells, and packages

Options:
  --reload     Reload Hyprland and start the matching shell (if in a session)
  --packages   Also install packages for the target profile (paru -S --needed)

Notes:
  - Both desktops use the SAME quickshell binary (/usr/bin/qs).
  - II and Caelestia configs live in separate folders:
      ~/.config/quickshell/ii
      ~/.config/quickshell/caelestia
  - You do NOT need to uninstall one to use the other.
    Keep both package sets installed; only one shell runs at a time.
  - switch-desktop always stops the other shell before activating a profile.

After switching without --reload, log out and back into Hyprland.
EOF
}

in_hypr_session() {
    command -v hyprctl &>/dev/null && hyprctl monitors &>/dev/null 2>&1
}

stop_all_shells() {
    echo "==> Stopping shells"
    qs -c caelestia kill 2>/dev/null || true
    qs -c ii kill 2>/dev/null || true
    pkill -x quickshell 2>/dev/null || true
    sleep 0.3
}

start_ii_shell() {
    if pgrep -fa 'qs.*(^| )ii( |$)' &>/dev/null; then
        echo "==> II shell already running"
        return 0
    fi
    echo "==> Starting II shell (qs -c ii)"
    nohup qs -c ii >/dev/null 2>&1 &
}

start_caelestia_shell() {
    if pgrep -fa 'qs.*caelestia' &>/dev/null; then
        echo "==> Caelestia shell already running"
        return 0
    fi
    echo "==> Starting Caelestia shell"
    if command -v caelestia &>/dev/null; then
        caelestia shell -d
    else
        nohup qs -c caelestia >/dev/null 2>&1 &
    fi
}

reload_desktop() {
    if ! in_hypr_session; then
        echo "==> Not in a Hyprland session; skip live reload (log out/in instead)"
        return 0
    fi
    echo "==> Reloading Hyprland"
    hyprctl reload
    sleep 0.8
}

install_packages() {
    local profile="$1"
    local -a packages=()
    local pkg

    if ! command -v paru &>/dev/null && ! command -v yay &>/dev/null; then
        echo "WARN: no AUR helper found; install packages manually" >&2
        return 0
    fi

    local helper
    helper="$(command -v paru || command -v yay)"

    case "$profile" in
        ii) packages=("${II_PACKAGES[@]}") ;;
        caelestia) packages=("${CAELESTIA_PACKAGES[@]}") ;;
    esac

    echo "==> Ensuring packages for $profile"
    for pkg in "${packages[@]}"; do
        if pacman -Q "$pkg" &>/dev/null; then
            echo "  ok  $pkg"
        else
            echo "  get $pkg"
            "$helper" -S --needed --noconfirm "$pkg"
        fi
    done
}

current_profile() {
    if [[ -f "$STATE_FILE" ]]; then
        tr -d '[:space:]' <"$STATE_FILE"
        return
    fi
    if [[ -L "$CONFIG/hypr" ]] && readlink "$CONFIG/hypr" | grep -qi caelestia; then
        echo caelestia
    else
        echo ii
    fi
}

save_ii_profile() {
    mkdir -p "$PROFILE_STORE/ii"
    local item src
    for item in "${II_ITEMS[@]}"; do
        src="$CONFIG/$item"
        [[ -e "$src" && ! -L "$src" ]] || continue
        rm -rf "$PROFILE_STORE/ii/$item"
        cp -a "$src" "$PROFILE_STORE/ii/$item"
    done
}

seed_ii_profile() {
    if [[ -d "$PROFILE_STORE/ii/hypr" ]]; then
        return 0
    fi
    if [[ ! -d "$BACKUP/hypr" ]]; then
        echo "ERROR: II profile missing and backup not found at $BACKUP" >&2
        exit 1
    fi
    echo "==> Seeding II profile from backup"
    mkdir -p "$PROFILE_STORE/ii"
    cp -a "$BACKUP/hypr" "$PROFILE_STORE/ii/"
    local item
    for item in fish foot btop starship.toml; do
        [[ -e "$BACKUP/$item" ]] && cp -a "$BACKUP/$item" "$PROFILE_STORE/ii/"
    done
}

remove_config_item() {
    local item="$1"
    local target="$CONFIG/$item"
    [[ -e "$target" || -L "$target" ]] || return 0
    if [[ -L "$target" ]]; then
        rm "$target"
    elif [[ -d "$target" ]]; then
        rm -rf "$target"
    else
        rm -f "$target"
    fi
}

install_caelestia_item() {
    local item="$1"
    local repo_path="$CAELESTIA_REPO/$item"
    local target="$CONFIG/$item"
    [[ -e "$repo_path" ]] || return 0
    remove_config_item "$item"
    ln -sfn "$(realpath "$repo_path")" "$target"
}

install_ii_item() {
    local item="$1"
    local source_path="$PROFILE_STORE/ii/$item"
    local target="$CONFIG/$item"
    [[ -e "$source_path" ]] || return 0
    remove_config_item "$item"
    cp -a "$source_path" "$target"
}

activate_caelestia() {
    local do_reload="${1:-0}"
    local do_packages="${2:-0}"
    local active
    active="$(current_profile)"

    stop_all_shells

    if [[ "$active" == "ii" ]]; then
        echo "==> Saving current II config"
        save_ii_profile
    fi

    echo "==> Activating Caelestia configs"
    mkdir -p "$CONFIG/caelestia"
    touch "$CONFIG/caelestia/hypr-vars.conf" "$CONFIG/caelestia/hypr-user.conf"

    local item
    for item in "${CAELESTIA_ITEMS[@]}"; do
        install_caelestia_item "$item"
    done

    if [[ -x "$CAELESTIA_REPO/shell-extension/install.sh" ]]; then
        bash "$CAELESTIA_REPO/shell-extension/install.sh"
    fi

    mkdir -p "$(dirname "$STATE_FILE")"
    echo caelestia >"$STATE_FILE"

    [[ "$do_packages" == "1" ]] && install_packages caelestia

    if [[ "$do_reload" == "1" ]]; then
        reload_desktop
        start_caelestia_shell
    fi

    echo
    echo "Active profile: caelestia"
    echo "Shell: caelestia shell -d  (same quickshell, config: ~/.config/quickshell/caelestia)"
    if [[ "$do_reload" != "1" ]]; then
        echo "Run with --reload while in Hyprland, or log out/in."
    fi
}

activate_ii() {
    local do_reload="${1:-0}"
    local do_packages="${2:-0}"

    stop_all_shells
    seed_ii_profile

    echo "==> Activating illogical-impulse configs"
    local item
    for item in "${CAELESTIA_ITEMS[@]}"; do
        if [[ " ${II_ITEMS[*]} " == *" $item "* ]]; then
            install_ii_item "$item"
        else
            remove_config_item "$item"
        fi
    done

    mkdir -p "$(dirname "$STATE_FILE")"
    echo ii >"$STATE_FILE"

    [[ "$do_packages" == "1" ]] && install_packages ii

    if [[ "$do_reload" == "1" ]]; then
        reload_desktop
        start_ii_shell
    fi

    echo
    echo "Active profile: ii"
    echo "Shell: qs -c ii  (same quickshell, config: ~/.config/quickshell/ii)"
    if [[ "$do_reload" != "1" ]]; then
        echo "Run with --reload while in Hyprland, or log out/in."
    fi
}

show_status() {
    local active pkg
    active="$(current_profile)"
    echo "Active profile: $active"
    echo "State file:     $STATE_FILE"
    echo "II store:       $PROFILE_STORE/ii"
    echo "Caelestia repo: $CAELESTIA_REPO"
    echo
    echo "hypr:"
    if [[ -L "$CONFIG/hypr" ]]; then
        echo "  symlink -> $(readlink "$CONFIG/hypr")"
    elif [[ -d "$CONFIG/hypr" ]]; then
        echo "  directory ($(test -f "$CONFIG/hypr/hyprland.lua" && echo 'II lua' || echo 'conf'))"
    else
        echo "  missing"
    fi
    echo
    echo "quickshell profiles:"
    for p in ii caelestia; do
        [[ -d "$CONFIG/quickshell/$p" ]] && echo "  $p: present" || echo "  $p: missing"
    done
    echo
    echo "running shells:"
    pgrep -fa 'quickshell|qs -c' 2>/dev/null || echo "  none"
    echo
    echo "shared binary: $(command -v quickshell || echo missing)"
    echo
    echo "II packages:"
    for pkg in "${II_PACKAGES[@]}"; do
        pacman -Q "$pkg" &>/dev/null && echo "  installed  $pkg" || echo "  missing    $pkg"
    done
    echo "Caelestia packages:"
    for pkg in "${CAELESTIA_PACKAGES[@]}"; do
        pacman -Q "$pkg" &>/dev/null && echo "  installed  $pkg" || echo "  missing    $pkg"
    done
}

main() {
    local cmd=""
    local do_reload=0
    local do_packages=0

    for arg in "$@"; do
        case "$arg" in
            --reload) do_reload=1 ;;
            --packages) do_packages=1 ;;
            -h|--help|help)
                usage
                exit 0
                ;;
            ii|caelestia|status)
                [[ -z "$cmd" ]] && cmd="$arg"
                ;;
            *)
                echo "Unknown argument: $arg" >&2
                usage >&2
                exit 1
                ;;
        esac
    done

    case "${cmd:-status}" in
        ii) activate_ii "$do_reload" "$do_packages" ;;
        caelestia) activate_caelestia "$do_reload" "$do_packages" ;;
        status) show_status ;;
        *)
            usage >&2
            exit 1
            ;;
    esac
}

main "$@"
