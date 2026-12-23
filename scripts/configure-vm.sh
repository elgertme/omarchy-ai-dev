#!/bin/bash
# Stage 2: VM settings, after remote access works.
# Dry run (state report) by default. Each change needs --apply and its own flag.
# Never reboots, never removes services, never touches the Proxmox API.
# DRAFT: the apply paths have not been run. See docs/provisioning.md.
set -euo pipefail

APPLY=0 ISOLATED=0 AGENT=0 AWAKE=0 NOSLEEP=0
CHANNEL=/dev/virtio-ports/org.qemu.guest_agent.0
SLEEP_CONF=/etc/systemd/sleep.conf.d/omarchy-sleep-disabled.conf
STAY_AWAKE="$HOME/.local/state/omarchy/indicators/stay-awake"
TOGGLES="$HOME/.local/state/omarchy/toggles"

usage() {
  cat <<'USAGE'
Usage: configure-vm.sh [--apply --isolated-network-confirmed <features>]

  (no options)     Report current state; change nothing
  --guest-agent    Install and start the QEMU guest agent
  --keep-awake     No idle screensaver or idle screen lock
  --disable-sleep  Block suspend and hibernation
USAGE
}

while (($#)); do
  case "$1" in
    --apply) APPLY=1 ;;
    --isolated-network-confirmed) ISOLATED=1 ;;
    --guest-agent) AGENT=1 ;;
    --keep-awake) AWAKE=1 ;;
    --disable-sleep) NOSLEEP=1 ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
yesno() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }
can() {
  busctl call org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager "$1" 2>/dev/null |
    awk '{gsub(/"/, "", $2); print $2}'
}

report() {
  step "State"
  say "Guest agent package:     $(yesno pacman -Qq qemu-guest-agent)"
  say "Guest agent channel:     $(yesno test -e "$CHANNEL")"
  say "Guest agent active:      $(yesno systemctl -q is-active qemu-guest-agent.service)"
  say "Stay awake (no idle):    $(yesno test -f "$STAY_AWAKE")"
  say "Screensaver off:         $(yesno test -f "$TOGGLES/screensaver-off")"
  say "Suspend hidden in menu:  $(yesno test -f "$TOGGLES/suspend-off")"
  say "Sleep blocked by config: $(yesno test -f "$SLEEP_CONF")"
  say "logind CanSuspend:       $(can CanSuspend)"
  say "logind CanHibernate:     $(can CanHibernate)"
}

((EUID != 0)) || die "Run as your normal user, not root."
command -v omarchy >/dev/null || die "This is not Omarchy."
report

if ((!APPLY)); then
  say ""
  say "Nothing was changed."
  exit 0
fi

((ISOLATED)) || die "--apply needs --isolated-network-confirmed."
((AGENT || AWAKE || NOSLEEP)) || die "--apply needs at least one feature flag."
[[ $(systemd-detect-virt 2>/dev/null || true) == "kvm" ]] || die "Not a KVM guest."
[[ -t 0 ]] || die "--apply needs an interactive terminal."
status=0

if ((AGENT)); then
  step "QEMU guest agent"
  omarchy pkg add qemu-guest-agent
  if [[ -e $CHANNEL ]]; then
    # Started by a udev rule on later boots; there is nothing to `enable`.
    sudo systemctl daemon-reload
    sudo udevadm control --reload
    sudo systemctl start qemu-guest-agent.service
    systemctl -q is-active qemu-guest-agent.service || die "The guest agent did not start."
    say "Active. Check on the Proxmox host: qm agent <vmid> ping"
  else
    say "No virtio channel. In Proxmox: VM > Options > QEMU Guest Agent > Enabled."
    say "Then shut the VM down fully and start it (a guest reboot is not enough),"
    say "and run this again. Nothing is shut down by this script."
    status=3
  fi
fi

if ((AWAKE)); then
  step "No idle screensaver or lock"
  omarchy toggle idle stay-awake
  omarchy-toggle screensaver-off on
  say "Manual locking still works and blanks the display."
fi

if ((NOSLEEP)); then
  step "Block suspend and hibernation"
  omarchy-toggle suspend-off on
  if [[ -e $SLEEP_CONF ]]; then
    say "$SLEEP_CONF exists; left as it is."
  else
    printf '[Sleep]\nAllowSuspend=no\nAllowHibernation=no\nAllowSuspendThenHibernate=no\nAllowHybridSleep=no\n' |
      sudo install -D -m 644 /dev/stdin "$SLEEP_CONF"
  fi
fi

report
say ""
say "No reboot was performed. Reboot when convenient and run this again without options."
exit "$status"
