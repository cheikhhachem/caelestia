#!/usr/bin/env bash
# Packages changed for caelestia install.fish on 2026-06-13.
# Restore ~/.config from ~/.config.bak-caelestia-20260613 before reverting.
#
#   ./caelestia-installed-packages.sh list      # show added / removed packages
#   ./caelestia-installed-packages.sh remove    # uninstall caelestia packages
#   ./caelestia-installed-packages.sh restore-ii # reinstall illogical-impulse quickshell
#   ./caelestia-installed-packages.sh revert    # remove + restore-ii (full package revert)

set -euo pipefail

# Installed for caelestia (remove on revert)
ADDED_PKGS=(
  caelestia-meta
  caelestia-shell
  caelestia-cli
  qtengine
  quickshell-git
  foot
  aubio
  gpu-screen-recorder
  inotify-tools
  app2unit-git
  libcava
  python-materialyoucolor
  papirus-icon-theme
  trash-cli
  ttf-cascadia-code-nerd
)

# Removed so caelestia-shell could start (reinstall on revert)
REMOVED_PKGS=(
  illogical-impulse-quickshell-git
)

# Pulled in only as make/build dependencies
MAKE_ONLY_PKGS=(
  python-uv
  pybind11
  python-anyio
  python-build
  python-distlib
  python-editables
  python-hatch
  python-hatch-vcs
  python-hatchling
  python-httpcore
  python-httpx
  python-hyperlink
  python-installer
  python-jaraco.classes
  python-jeepney
  python-keyring
  python-markdown-it-py
  python-mdurl
  python-pathspec
  python-pexpect
  python-pluggy
  python-ptyprocess
  python-pyproject-hooks
  python-python-discovery
  python-rich
  python-secretstorage
  python-setuptools-scm
  python-shellingham
  python-tomli-w
  python-tomlkit
  python-trove-classifiers
  python-userpath
  python-vcs-versioning
  python-virtualenv
)

ALL_ADDED_PKGS=("${ADDED_PKGS[@]}" "${MAKE_ONLY_PKGS[@]}")

aur_helper() {
  if command -v paru >/dev/null 2>&1; then
    echo paru
  elif command -v yay >/dev/null 2>&1; then
    echo yay
  else
    echo "No AUR helper found (paru/yay)." >&2
    return 1
  fi
}

list_packages() {
  echo "Added for caelestia (${#ADDED_PKGS[@]}):"
  printf '  %s\n' "${ADDED_PKGS[@]}"
  echo
  echo "Removed for caelestia — reinstall on revert (${#REMOVED_PKGS[@]}):"
  printf '  %s\n' "${REMOVED_PKGS[@]}"
  echo
  echo "Make-only (${#MAKE_ONLY_PKGS[@]}):"
  printf '  %s\n' "${MAKE_ONLY_PKGS[@]}"
  echo
  echo "Quickshell swap:"
  echo "  paru -Rns illogical-impulse-quickshell-git"
  echo "  paru -S quickshell-git"
}

remove_packages() {
  local helper installed=() pkg orphans

  helper=$(aur_helper)

  for pkg in "${ALL_ADDED_PKGS[@]}"; do
    if pacman -Q "$pkg" &>/dev/null; then
      installed+=("$pkg")
    fi
  done

  if ((${#installed[@]} == 0)); then
    echo "None of the added caelestia packages are installed."
    return 0
  fi

  echo "Will remove ${#installed[@]} added package(s):"
  printf '  %s\n' "${installed[@]}"
  echo
  read -r -p "Continue? [y/N] " confirm
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    return 0
  fi

  if pacman -Q caelestia-meta &>/dev/null; then
    sudo pacman -Rns --noconfirm caelestia-meta || true
  fi

  "$helper" -Rns "${installed[@]}"

  orphans=($(pacman -Qtdq 2>/dev/null || true))
  if ((${#orphans[@]})); then
    echo
    echo "Orphaned dependencies:"
    printf '  %s\n' "${orphans[@]}"
    read -r -p "Remove orphans too? [y/N] " orphans_confirm
    if [[ "$orphans_confirm" =~ ^[Yy]$ ]]; then
      sudo pacman -Rns --noconfirm "${orphans[@]}"
    fi
  fi

  echo "Caelestia packages removed."
  echo "Run './caelestia-installed-packages.sh restore-ii' to get illogical-impulse quickshell back."
}

restore_ii_packages() {
  local helper missing=() pkg

  helper=$(aur_helper)

  for pkg in "${REMOVED_PKGS[@]}"; do
    if ! pacman -Q "$pkg" &>/dev/null; then
      missing+=("$pkg")
    fi
  done

  if pacman -Q quickshell-git &>/dev/null; then
    echo "quickshell-git is still installed and conflicts with illogical-impulse-quickshell-git."
    read -r -p "Remove quickshell-git first? [Y/n] " remove_qs
    if [[ ! "$remove_qs" =~ ^[Nn]$ ]]; then
      "$helper" -Rns quickshell-git
    else
      echo "Cancelled. Remove quickshell-git manually, then retry."
      return 1
    fi
  fi

  if ((${#missing[@]} == 0)); then
    echo "Already installed: ${REMOVED_PKGS[*]}"
    return 0
  fi

  echo "Will reinstall: ${missing[*]}"
  read -r -p "Continue? [y/N] " confirm
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    return 0
  fi

  "$helper" -S "${missing[@]}"
  echo "illogical-impulse quickshell restored."
  echo "Restore ~/.config from backup, then log out/in."
}

revert_packages() {
  echo "Full package revert (caelestia off, illogical-impulse quickshell back)."
  echo "Restore ~/.config from ~/.config.bak-caelestia-20260613 first if you have not already."
  echo
  read -r -p "Continue? [y/N] " confirm
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    return 0
  fi

  remove_packages
  restore_ii_packages
}

case "${1:-list}" in
  list)
    list_packages
    ;;
  remove)
    remove_packages
    ;;
  restore-ii)
    restore_ii_packages
    ;;
  revert)
    revert_packages
    ;;
  *)
    echo "Usage: $0 [list|remove|restore-ii|revert]" >&2
    exit 1
    ;;
esac
