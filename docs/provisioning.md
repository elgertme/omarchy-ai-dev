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
| `--apply`, stage 2, all three features | Run once on an existing VM and rerun without errors; settings held after a shutdown and start; no manual idle wait yet |
| Background service and reboot | Done **by hand** on one VM, not with these scripts |

## Order of work

The [README](../README.md) is the procedure: manual setup first, then one command, then [providers](providers.md).

The command is `install.sh`, fetched from `https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/main/install.sh`.

## Stage 1: bootstrap (post-setup)

```bash
./scripts/bootstrap.sh                                        # dry run
./scripts/bootstrap.sh --apply --isolated-network-confirmed
```

| Option | Effect |
| --- | --- |
| `--update` | Runs `omarchy update -y` first. Never reboots; stops if the kernel was replaced |
| `--skip-github` | Leaves Git and GitHub alone |

**Requires, done by hand:** Claude Code installed and signed in, T3 Code installed, desktop **Local environment** off, and no other T3 server running. It stops with status 3 if something is missing.

**Changes:** optional update; Git identity and GitHub CLI sign-in where missing; linger; `t3 up --connect`. It does not change sudo, Docker, login, SSH, hostname, network or T3 desktop settings.

No MCP pairing step is run. `t3 pair` and `t3 mcp url` are for other devices and outside agents; never paste their output into chat or a repository.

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
```

Sudo, Docker, login and SSH settings were made by hand; undo them from the Omarchy menu. For the service, see [persistent service: roll back](persistent-service.md#roll-back).

## Not covered yet

- Automating any of the manual steps
- Proxmox VM creation and network isolation
- Pinning a T3 version: the Omarchy installer takes the latest release, which may differ from 0.1.17
- Placeholders: backups, restore test, extra packages, monitoring

## Public repository

This repository is public, including its history and the notes about the first VM. No license file is included yet.

`install.sh` is downloaded from `main` and runs the scripts on `main`, so anything pushed there is what new VMs run; review before pushing. `--ref <commit>` pins the scripts to an earlier commit of `main`. Keep sign-ins interactive, and never put tokens or authenticated URLs in files or commands.
