#!/bin/bash
# Stage 1: set up a fresh Omarchy VM for AI development.
# Dry run by default. Changes are made only with --apply. Safe to rerun.
# Never reboots, never runs `t3 pair`, holds no credentials.
# DRAFT: not yet run end to end on a fresh VM. See docs/provisioning.md.
set -euo pipefail

APPLY=0 ISOLATED=0 UPDATE=0 GITHUB=1 SUDO_OPT=0 UNLOCK_OPT=0
T3_HOME="${T3CODE_HOME:-$HOME/.t3}"
APPIMAGE="$HOME/.local/share/t3code/T3-Code.AppImage"
SETTINGS="$T3_HOME/userdata/desktop-settings.json"
RUNTIME="$T3_HOME/userdata/server-runtime.json"

usage() {
  cat <<'USAGE'
Usage: bootstrap.sh [--apply --isolated-network-confirmed] [options]

  (no options)                  Dry run: show state and planned steps
  --apply                       Make changes (needs a local terminal)
  --isolated-network-confirmed  Required with --apply: you checked the VM network
  --update                      Run `omarchy update -y` first (never reboots)
  --skip-github                 Skip Git identity and GitHub sign-in
  --enable-passwordless-sudo    Opt in: any process of yours can become root
  --enable-auto-unlock          Opt in: boot without the disk passphrase
USAGE
}

while (($#)); do
  case "$1" in
    --apply) APPLY=1 ;;
    --isolated-network-confirmed) ISOLATED=1 ;;
    --update) UPDATE=1 ;;
    --skip-github) GITHUB=0 ;;
    --enable-passwordless-sudo) SUDO_OPT=1 ;;
    --enable-auto-unlock) UNLOCK_OPT=1 ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
checkpoint() { printf '\nMANUAL CHECKPOINT: %s\nThen run this script again.\n' "$*"; exit 3; }
confirm() {
  local answer
  read -r -p "$1 Type yes to continue: " answer
  [[ $answer == "yes" ]]
}

# --- read-only probes (the only things a dry run executes) ---
linger_on() { [[ $(loginctl show-user "$(id -un)" -p Linger --value 2>/dev/null) == "yes" ]]; }
service_active() { systemctl --user -q is-active t3code.service 2>/dev/null; }
local_env_off() { [[ -f $SETTINGS ]] && jq -e '.localEnvironmentEnabled == false' "$SETTINGS" >/dev/null 2>&1; }
root_is_luks() { lsblk -nsrpo FSTYPE "$(findmnt -nvo SOURCE /)" 2>/dev/null | grep -qx crypto_LUKS; }
# Prints: service, other (desktop or hand-started server) or none.
server_owner() {
  local pid
  pid=$(jq -r '.pid // empty' "$RUNTIME" 2>/dev/null) || pid=""
  if [[ ! $pid =~ ^[0-9]+$ || ! -r /proc/$pid/cgroup ]]; then
    echo none
  elif grep -q '/t3code\.service' "/proc/$pid/cgroup"; then
    echo service
  elif grep -qiE 't3' "/proc/$pid/cgroup" "/proc/$pid/cmdline"; then
    echo other
  else
    echo none
  fi
}
inside_t3() { [[ -n ${T3CODE_THREAD_ID:-} ]] || grep -qE 't3code' /proc/self/cgroup; }
yesno() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }

step "Preflight"
((EUID != 0)) || die "Run as your normal user, not root."
for cmd in omarchy pacman systemctl loginctl jq git lsblk findmnt; do
  command -v "$cmd" >/dev/null || die "Missing command: $cmd (is this Omarchy?)"
done
virt=$(systemd-detect-virt 2>/dev/null || true)
omarchy_version=$(pacman -Q omarchy 2>/dev/null | awk '{print $2}')
say "Virtualization:        ${virt:-unknown} (expected kvm)"
say "Omarchy:               ${omarchy_version:-unknown} (interfaces checked on 4.6.2)"
say "Existing T3 home:      $(yesno test -d "$T3_HOME") (kept, never deleted)"
say "T3 desktop app:        $(yesno test -x "$APPIMAGE")"
say "Claude Code:           $(yesno command -v claude)"
say "GitHub CLI:            $(yesno command -v gh)"
say "Git identity set:      $(yesno git config --global --get user.name)"
say "Linger:                $(yesno linger_on)"
say "T3 server owner:       $(server_owner)"
say "t3code.service active: $(yesno service_active)"
say "Desktop local env off: $(yesno local_env_off)"
say "Root disk is LUKS:     $(yesno root_is_luks)"

if ((!APPLY)); then
  step "Dry run: planned steps"
  ((UPDATE)) && say "- omarchy update -y (stops if a manual reboot is then needed)"
  ((GITHUB)) && say "- Git identity, GitHub CLI browser sign-in, gh auth setup-git"
  ((SUDO_OPT)) && say "- Passwordless sudo (Omarchy asks to confirm)"
  ((UNLOCK_OPT)) && say "- Automatic disk unlock (Omarchy asks to confirm)"
  say "- Claude Code and browser sign-in"
  say "- T3 Code desktop (stable), not launched"
  say "- MANUAL: open T3 desktop and turn Local environment off"
  say "- Linger, then 't3 up --connect' (browser sign-in, background service)"
  say ""
  say "Nothing was changed. Add --apply --isolated-network-confirmed to run."
  exit 0
fi

((ISOLATED)) || die "--apply needs --isolated-network-confirmed."
[[ -t 0 && -t 1 ]] || die "--apply needs an interactive terminal."
inside_t3 && die "Run from a regular terminal or the console, not from inside T3. The handoff would cut this session."
[[ $virt == "kvm" ]] || die "Not a KVM guest."
[[ $omarchy_version == 4.6.* ]] || confirm "Omarchy ${omarchy_version:-unknown} is untested." || exit 1
confirm "Set up this VM (network isolated, console available)?" || exit 1

if ((UPDATE)); then
  step "Update"
  # -y skips the confirmation and only reports, never performs, a needed reboot.
  omarchy update -y
  # Same test Omarchy uses: the running kernel's modules are no longer packaged.
  if ! pacman -Qo "/usr/lib/modules/$(uname -r)/modules.builtin" >/dev/null 2>&1; then
    checkpoint "the update replaced the running kernel. Reboot with 'omarchy system reboot'."
  fi
fi

if ((GITHUB)); then
  step "Git identity"
  name=$(git config --global user.name || true)
  email=$(git config --global user.email || true)
  if [[ -z $name || -z $email ]]; then
    say "Use a verified email of the account for this VM, or its GitHub noreply address"
    say "(GitHub: Settings > Emails). The address is stored in commits."
    [[ -n $name ]] || read -r -p "Git author name: " name
    [[ -n $email ]] || read -r -p "Git author email: " email
    [[ -n $name && $email == *@*.* ]] || die "Name and a valid-looking email are required."
    omarchy setup git --name "$name" --email "$email"
  else
    say "Keeping the existing Git identity."
  fi

  step "GitHub sign-in"
  read -r -p "Expected GitHub username for this VM: " expected
  [[ -n $expected ]] || die "A username is required (or use --skip-github)."
  omarchy pkg add github-cli
  if ! gh auth status --hostname github.com >/dev/null 2>&1; then
    say "MANUAL: finish the sign-in in the browser with the one-time code shown."
    say "Check that the browser is signed in to the right account."
    gh auth login --hostname github.com --git-protocol https --web
  fi
  actual=$(gh api user --jq .login)
  [[ ${actual,,} == "${expected,,}" ]] || die "gh is signed in as '$actual', not '$expected'. Nothing was logged out; fix it and rerun."
  gh auth setup-git
  git config --global --get-regexp '^credential\..*\.helper$' | grep -q 'gh auth git-credential' ||
    die "Git is not using gh for GitHub credentials."
  say "Verified: gh account '$actual', Git credential helper set."
fi

if ((SUDO_OPT)); then
  step "Passwordless sudo"
  if omarchy-sudo-passwordless --active; then
    say "Already on."
  else
    omarchy sudo passwordless permanent
  fi
fi

if ((UNLOCK_OPT)); then
  step "Automatic disk unlock"
  say "The key is stored in the boot image: copies of this disk can be opened."
  if ! root_is_luks; then
    say "Root disk is not LUKS; nothing to do."
  elif omarchy-setup-security-passwordless-login --active; then
    say "Already on."
  else
    omarchy setup security passwordless login always
  fi
fi

step "Claude Code"
command -v claude >/dev/null || omarchy install ai cli claude
claude=$(command -v claude || echo /usr/bin/claude)
if ! "$claude" auth status >/dev/null 2>&1; then
  say "MANUAL: finish the Claude sign-in in the browser."
  "$claude" auth login
  "$claude" auth status >/dev/null 2>&1 || die "Claude is not signed in."
fi
say "Claude is installed and signed in."

step "T3 Code desktop"
if [[ -x $APPIMAGE ]]; then
  say "Already installed."
else
  omarchy install ai t3 code stable --no-launch
fi

step "Hand the server over to a background service"
owner=$(server_owner)
if ! local_env_off; then
  service_active && die "The service runs but desktop Local environment is not off. See 'Roll back' in docs/persistent-service.md."
  say "Turning it off stops this desktop's server, agents, terminals and any relay."
  checkpoint "open T3 Code, then Settings > Connections > Local environment: turn it off and choose 'Restart and turn off'."
fi
[[ $owner != "other" ]] || die "Another T3 server still owns $T3_HOME. Stop it first; nothing was stopped."

t3=$(command -v t3 || echo "$HOME/.local/bin/t3")
[[ -x $t3 ]] || checkpoint "open T3 Code once so that it creates the 't3' command."

if ! linger_on; then
  sudo loginctl enable-linger "$(id -un)"
  linger_on || die "Linger could not be enabled."
fi

connected() {
  "$t3" connect status --json 2>/dev/null | jq -e '.linked == true and .reachability.status == "reachable"' >/dev/null
}
if service_active && connected; then
  say "Service is active and T3 Connect is reachable; nothing to do."
else
  say "Next: 't3 up --connect' installs or restarts the background service and"
  say "opens the T3 sign-in. A restart stops running agent turns."
  confirm "Continue?" || exit 1
  "$t3" up --connect --base-dir "$T3_HOME"
fi

step "Verify"
service_active || die "t3code.service is not active."
systemctl --user -q is-enabled t3code.service || die "t3code.service is not enabled."
[[ $(server_owner) == "service" ]] || die "The T3 server is not owned by the service."
connected || die "T3 Connect is not reachable yet. Check: t3 connect status"
say "OK: service active and enabled, linger on, T3 Connect reachable."
say ""
say "MANUAL, to finish:"
say "- Connect the desktop app and other devices through your T3 account."
say "- Check that an agent in T3 can use the T3 tools (MCP). No separate pairing is run here."
say "- Stage 2: scripts/configure-vm.sh. Then test a reboot from the console."
