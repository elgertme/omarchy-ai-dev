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

The [README](../README.md) is the procedure: prerequisites, then `start.sh`, which opens the [`/omarchy-ai-dev` skill](../.claude/skills/omarchy-ai-dev/SKILL.md), which uses the scripts below and [providers](providers.md). Without the skill, see the README's troubleshooting section (`install.sh`).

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

## Optional: file backups (Time Machine)

Manual, after the VM works. [jankeesvw/omarchy-time-machine](https://github.com/jankeesvw/omarchy-time-machine) is an MIT-licensed Omarchy bar plugin around restic. **These steps were not run;** they come from its source at commit `75489b6` (2026-12-03) and its README.

### Why this one

It adds a bar panel, schedules and a restore browser to Omarchy, and the backups stay ordinary restic repositories. It is young, has one main author and is a large shell script. Déjà Dup (restic), Pika Backup and Vorta (Borg) are established desktop alternatives; plain restic with a systemd timer has the least to audit. None was compared hands-on.

Keep Proxmox Backup Server for whole-VM recovery. This adds file and folder restore from a second place.

### 1. Prepare a destination

- Use storage **separate** from the VM and from the Proxmox Backup Server datastore, with its own credentials. Never give this VM PBS credentials.
- Open only that host and port from the VM's isolated network. Do not join the VM to your trusted network for this.
- Preferred: [restic rest-server](https://github.com/restic/rest-server) with `--append-only --private-repos` and a user for this VM only. The VM can then add backups but not delete them.
- SFTP, S3 and local drives also work, but these credentials usually let a compromised VM delete its own backups. A second virtual disk on the same host is not an independent copy.

### 2. Install and enable

```bash
omarchy pkg add restic
omarchy plugin add https://github.com/jankeesvw/omarchy-time-machine --enable
tm=~/.config/omarchy/plugins/jankeesvw.time-machine/bin/omarchy-time-machine
```

Plugins run **unsandboxed** inside the Omarchy shell, and this installs the latest commit. Read it before confirming. Update later with `omarchy plugin update jankeesvw.time-machine`, after reviewing the changes. The `tm` line lasts for one terminal.

### 3. Configure

```bash
"$tm" config create     # writes ~/.config/omarchy-time-machine/config.json
```

Edit that file: set `repository` to your destination and choose a `schedule` (the starter value `*-*-* 03:00:00` is nightly). For rest-server, use `rest:https://<host>:8000/<user>/` and put the login in `~/.config/omarchy-time-machine/backup-drive.env`, mode 600:

```bash
RESTIC_REST_USERNAME=<user>
RESTIC_REST_PASSWORD=<password>
```

### 4. Encryption password

```bash
"$tm" key set --dest backup-drive     # typed hidden
```

It is stored **unencrypted** (mode 600) in `~/.config/omarchy-time-machine/`. **Save a copy in a password manager outside this VM now.** Without it the backups cannot be opened. Then:

```bash
"$tm" init --dest backup-drive
```

### 5. Exclusions

Create `~/.config/omarchy-time-machine/excludes.txt`. Nothing is excluded by default except folders marked as caches. A starting point:

```text
/home/*/.cache
/home/*/.local/share/Trash
/home/*/.local/share/t3code
/home/*/.t3/runtime
/home/*/.config/omarchy-time-machine/*.key
/home/*/.config/omarchy-time-machine/*.env
/home/*/Downloads
/home/*/Restored
node_modules
```

Remove any line that covers something you want. The backup still holds sign-ins and keys (`~/.ssh`, `~/.claude`, `~/.t3`, GitHub CLI), so protect the password. Do not run a restored `~/.t3` while the original VM is running: both would share one identity.

### 6. Dry run, first backup, check

```bash
"$tm" backup --dest backup-drive --dry-run
"$tm" backup --dest backup-drive
"$tm" snapshots --dest backup-drive
"$tm" check --dest backup-drive
```

A dry run adds no snapshot, but may clear stale repository locks. `check` verifies structure, not file contents. To read some of the data too:

```bash
(
  cd ~/.config/omarchy-time-machine
  set -a; [ ! -f backup-drive.env ] || . ./backup-drive.env; set +a
  restic -r '<repository>' --password-file backup-drive.key check --read-data-subset=10%
)
```

### 7. Test restore

In the bar panel choose **Restore Files**, pick today and restore a small folder. It goes under `~/Restored/`, never over the original. Compare it with `diff -r <original> <restored copy>`. Also confirm from another trusted machine that the saved password opens the repository.

### 8. Turn on the schedule

```bash
"$tm" install
systemctl --user list-timers 'omarchy-time-machine@*'
```

These are user timers; the lingering that `bootstrap.sh` enables lets them run without a login. Rerun `install` after changing a schedule. After the first night, check that a new snapshot exists.

### Retention with append-only

After each backup the plugin runs `forget --prune` (default 7 daily, 4 weekly, 12 monthly, 3 yearly). An append-only server refuses it; the backup still counts as successful and the log notes the problem. Prune from a trusted machine, following [restic's append-only cautions](https://restic.readthedocs.io/en/stable/060_forget.html).

Files that change during a backup, such as live databases, may be inconsistent in a file copy.

To remove the plugin, follow [its uninstall steps](https://github.com/jankeesvw/omarchy-time-machine#uninstalling): removing the widget alone leaves the timers and password. Save the password first.

## Not covered yet

- Automating sign-ins or T3 settings
- Proxmox VM creation and network isolation
- Pinning a T3 version: the Omarchy installer takes the latest release, which may differ from 0.1.17
- Automating backups; extra packages and monitoring

## Public repository

This repository is public, including its history and the notes about the first VM. No license file is included yet.

`install.sh` is downloaded from `main` and runs the scripts on `main`, so anything pushed there is what new VMs run; review before pushing. `--ref <commit>` pins the scripts to an earlier commit of `main`. Keep sign-ins interactive, and never put tokens or authenticated URLs in files or commands.
