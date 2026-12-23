# Provisioning a new AI VM

Two scripts for a **fresh** Omarchy VM on Proxmox. This page and `scripts/` are generic: keep machine details, account names and test evidence out of them.

## Status

**Draft. Stage 2 has been applied once to an existing VM; nothing has been run end to end on a fresh VM.**

| Item | State |
| --- | --- |
| Command names and options | Read from the installed Omarchy 4.6.2 scripts and T3 0.1.17 help |
| Bash syntax | Checked with `bash -n`; `shellcheck` was not available |
| Dry runs | Run on an already configured VM, with no changes |
| `--apply`, stage 1 | **Never run** |
| `--apply`, stage 2, all three features | Run once on an existing VM and rerun without errors; not yet checked after a reboot, or with a manual idle wait |
| Background service and reboot | Done **by hand** on one VM, not with these scripts |

## Before you start

- A fresh Omarchy VM (KVM). Do **not** clone a VM that already has `~/.t3`: two machines would share one identity and relay credential.
- A network you have isolated and checked yourself. The scripts cannot verify it.
- The Proxmox console. No script uses the Proxmox API or reboots.
- Accounts for this VM: GitHub, Claude and T3.

## Getting the scripts onto the VM

**Warning: `bootstrap.sh --apply` has never been run.** Try it on a disposable VM with a snapshot first.

No GitHub sign-in is needed to clone. Check out the exact reviewed commit, then read the scripts before running them:

```bash
git clone https://github.com/elgertme/omarchy-ai-dev.git
cd omarchy-ai-dev
git checkout --detach 0e19fd6a8e2e81f3ffd71ab9ec901e167772fed1
less scripts/bootstrap.sh scripts/configure-vm.sh
```

Do not pipe a downloaded script into a shell. The pinned commit has the same scripts as when this was written; its copy of these docs is older. Run `--apply` in a local terminal on the VM: it asks for typed confirmations, names and browser sign-ins.

## Stage 1: bootstrap

Run at the console or in a local terminal, never inside T3.

```bash
./scripts/bootstrap.sh                                        # dry run
./scripts/bootstrap.sh --apply --isolated-network-confirmed
```

Add only what you want:

| Option | Effect |
| --- | --- |
| `--update` | Runs `omarchy update` first. Decline any reboot offer |
| `--skip-github` | Leaves Git and GitHub alone |
| `--enable-passwordless-sudo` | Any process of your user can become root, permanently |
| `--enable-auto-unlock` | Disk unlocks without a passphrase; anyone with a copy of the disk can open it |

The script stops at manual checkpoints; rerun it after each.

| Automated | Manual |
| --- | --- |
| Install GitHub CLI, Claude Code, T3 Code (stable) | Git name and email, expected GitHub username (prompted) |
| `omarchy setup git`, `gh auth setup-git`, account check | GitHub, Claude and T3 browser sign-ins |
| Linger, `t3 up --connect` after you confirm | Turning desktop **Local environment** off |
| Service and relay checks | Confirming Omarchy's security prompts and disk passphrase |
| | Connecting desktop and other devices; checking T3 tools (MCP) |

For the Git email, use a verified address of that account or its GitHub noreply address. The script checks only its shape.

No MCP pairing step is run: agents inside T3 get its tools from the server. `t3 pair` and `t3 mcp url` are for other devices and outside agents; run them yourself, and never paste their output into chat or a repo.

## Stage 2: VM settings

After remote access works:

```bash
./scripts/configure-vm.sh        # report only
./scripts/configure-vm.sh --apply --isolated-network-confirmed --guest-agent --keep-awake --disable-sleep
```

| Flag | What it does |
| --- | --- |
| `--guest-agent` | `omarchy pkg add qemu-guest-agent`, then starts it. A udev rule starts it on later boots |
| `--keep-awake` | `omarchy toggle idle stay-awake` and `omarchy-toggle screensaver-off on`: no idle screensaver or lock |
| `--disable-sleep` | Hides Suspend in the menu and writes `/etc/systemd/sleep.conf.d/omarchy-sleep-disabled.conf`, the file Omarchy uses on hardware that must not sleep. Omarchy has no user command for this |

**Display blanking:** Omarchy 4.6.2 blanks the display from its lock screen. With no idle lock there is no separate idle blanking to turn off. Locking by hand still blanks it. Proxmox console settings are outside the guest.

**Guest agent channel:** if `/dev/virtio-ports/org.qemu.guest_agent.0` is missing, enable **Options → QEMU Guest Agent** in Proxmox, then shut the VM down fully and start it. The script exits with status 3.

## Verify, including after a reboot

Record `cat /proc/sys/kernel/random/boot_id`, reboot from the console yourself and type nothing if auto-unlock is on. Then:

```bash
cat /proc/sys/kernel/random/boot_id      # must differ
./scripts/bootstrap.sh                   # service owner, linger, local env off
./scripts/configure-vm.sh                # agent active, stay awake, sleep blocked
systemctl --user is-enabled t3code.service
t3 connect status                        # do not paste its output
```

- Expect `CanSuspend: no` after `--disable-sleep`. `CanHibernate` shows `no` or `na`.
- Leave the VM idle for over 5 minutes: no screensaver or lock should appear.
- On the Proxmox host: `qm agent <vmid> ping`.

## Undo

```bash
omarchy toggle idle allow-idle
omarchy-toggle screensaver-off off
omarchy-toggle suspend-off off
sudo rm /etc/systemd/sleep.conf.d/omarchy-sleep-disabled.conf   # only if the script created it
omarchy sudo passwordless --disable
omarchy setup security passwordless login --disable
```

For the service, see [persistent service: roll back](persistent-service.md#roll-back).

## Not covered yet

- SSH server (`omarchy setup security sshd`, by hand)
- Proxmox VM creation and network isolation
- Pinning a T3 version: the Omarchy installer takes the latest release, which may differ from 0.1.17
- Placeholders: backups, restore test, extra packages, monitoring

## Public repository

This repository is public, including its history and the notes about the first VM. No license file is included yet.

A one-step installer is not provided. If one is added, publish it from a tag or commit with a checksum, keep sign-ins interactive, and never put tokens or authenticated URLs in files or commands.
