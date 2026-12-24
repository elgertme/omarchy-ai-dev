#!/bin/bash
# Read-only report of the omarchy-ai-dev setup state. Changes nothing, prints
# no secrets, keys or identifiers, and never calls a toggling command without
# --active.
set -uo pipefail

row() { printf '%-28s %s\n' "$1" "$2"; }
yn() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }
# First installed name wins: current releases first, then upcoming upstream.
first_cmd() {
  local c
  for c in "$@"; do
    if command -v "$c" >/dev/null 2>&1; then echo "$c"; return 0; fi
  done
  echo missing
}

command -v omarchy >/dev/null || { echo "This is not Omarchy."; exit 1; }

sudo_cmd=$(first_cmd omarchy-security-passwordless-sudo omarchy-sudo-passwordless)
login_cmd=$(first_cmd omarchy-security-passwordless-login omarchy-setup-security-passwordless-login)
docker_cmd=$(first_cmd omarchy-security-sudoless-docker omarchy-setup-security-sudoless-docker)
sshd_cmd=$(first_cmd omarchy-security-sshd omarchy-setup-security-sshd)

echo "== System"
row "Omarchy version" "$(pacman -Q omarchy 2>/dev/null | cut -d' ' -f2)"
row "Hostname" "$(uname -n)"
row "Running inside T3" "$([[ -n ${T3CODE_HOME:-} || -n ${T3CODE_CLI_PATH:-} ]] && echo possibly || echo no)"
row "Desktop session" "$([[ -n ${WAYLAND_DISPLAY:-} ]] && echo yes || echo no)"
row "Reboot required" "$([[ -e $HOME/.local/state/omarchy/reboot-required ]] && echo yes || echo 'not flagged')"

echo "== Commands found"
row "Passwordless sudo" "$sudo_cmd"
row "Passwordless login" "$login_cmd"
row "Sudoless Docker" "$docker_cmd"
row "SSH server" "$sshd_cmd"
row "T3 Code installer" "$(first_cmd omarchy-install-ai-t3-code)"

echo "== Manual bootstrap"
row "SSH server active" "$(yn systemctl is-active sshd.service)"
row "SSH server enabled" "$(yn systemctl is-enabled sshd.service)"
row "An SSH key is authorized" "$(yn test -s "$HOME/.ssh/authorized_keys")"
row "SSH password logins off" "$(yn test -e /etc/ssh/sshd_config.d/10-omarchy-hardening.conf)"
row "Claude Code installed" "$(yn command -v claude)"
row "Claude Code signed in" "$(yn claude auth status)"

echo "== Security opt-ins"
if [[ $sudo_cmd != missing ]]; then
  row "Passwordless sudo active" "$(yn "$sudo_cmd" --active)"
fi
row "User in docker group" "$([[ " $(id -nG "$USER") " == *" docker "* ]] && echo yes || echo no)"
if [[ $login_cmd != missing ]]; then
  row "Passwordless login active" "$(yn "$login_cmd" --active)"
  # Only the MODE line: the state file also holds a disk identifier.
  mode=$(sed -n 's/^MODE=//p' /var/lib/omarchy/passwordless-login 2>/dev/null)
  row "Passwordless login mode" "${mode:-none}"
fi

echo "== Appearance"
bg=$HOME/.local/state/omarchy/current/background
row "Theme" "$(omarchy theme current 2>/dev/null)"
row "Wallpaper" "$(omarchy theme bg current 2>/dev/null)"
row "Wallpaper file" "$(basename -- "$(readlink -f "$bg" 2>/dev/null)" 2>/dev/null)"
row "Built-in Omarchy wallpaper" "$(yn cmp -s "$bg" "$(omarchy theme dir tokyo-night 2>/dev/null)/backgrounds/omarchy.webp")"

echo "== T3 Code"
row "Desktop app installed" "$(yn test -f "$HOME/.local/share/t3code/T3-Code.AppImage")"
row "'t3' command" "$(yn command -v t3)"
settings=${T3CODE_HOME:-$HOME/.t3}/userdata/desktop-settings.json
row "Local environment off" "$(yn jq -e '.localEnvironmentEnabled == false' "$settings")"
row "Background service active" "$(yn systemctl --user is-active t3code.service)"
row "Lingering" "$(yn test -e "/var/lib/systemd/linger/$USER")"
