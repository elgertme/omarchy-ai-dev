# Build notes

How this Omarchy AI development VM was built, as far as it is known. These are first notes, to be completed after an interview about the original installation. Times and evidence from local logs are in [install reconstruction](install-reconstruction.md).

Source labels: **Observed** was checked from inside the VM. **Reported** comes from the user and was not checked. **Unknown** still needs an answer.

## Current VM (observed 2026-12-23)

| Item | Value |
| --- | --- |
| Name | `vm-o1` (VM-O1), KVM guest on Proxmox |
| CPU and memory | 7 vCPUs, about 16 GB RAM (15 GiB visible) |
| Disk | 300 GiB virtual disk. Root filesystem 298 GiB: 7.4 GiB used, 291 GiB free as measured in the guest. This says nothing about how Proxmox provisions it |
| Omarchy | 4.6.2-1, kernel 7.3.10-6-omarchy |
| Installer ISO | Still attached (`sr0`) |

## VM settings applied (2026-12-23)

Applied from an agent turn with the user's authorization. The script needs a terminal, so it was run under `script` to provide one:

```bash
./scripts/configure-vm.sh --apply --isolated-network-confirmed --guest-agent --keep-awake --disable-sleep
```

| Item | Observed afterwards |
| --- | --- |
| Guest agent | `qemu-guest-agent` 11.1.3-1 installed (the only package change), service active; started by udev rule |
| Idle screensaver and lock | Running shell reports `stayAwake: true`, idle disabled; `screensaver-off` flag set |
| Suspend and hibernation | logind answers `no` for suspend, hibernate, hybrid sleep and suspend-then-hibernate; Suspend hidden in the menu |
| Display blanking | No separate setting: Omarchy blanks from the lock screen. Manual locking still works |
| T3 | Service active with the same process and no restarts; T3 Connect reachable; desktop Local Environment still off |
| Rerun | Exit status 0, same state |

Previously none of these settings or files existed, so nothing was backed up; see [undo](provisioning.md#undo). The Proxmox backup and isolated VNet are as reported by the user and were not checked.

**Still to check:** `qm agent <vmid> ping` on the host; no screensaver, lock or blank screen after more than 5 idle minutes; settings after a reboot.

## Disk encryption

The user described the disk as "unencrypted". The guest shows otherwise:

| Check | Observed |
| --- | --- |
| `lsblk` | `sda2` is `crypto_LUKS`; `/`, `/home` and logs are on the `crypt` mapping `root` |
| `cryptsetup status root` | LUKS2, `aes-xts-plain64`, 512-bit key, active |
| `cryptsetup isLuks /dev/sda2` | Yes |
| Unlock | Kernel command line has `rd.luks.key=`; Omarchy passwordless-login drop-ins exist for mkinitcpio and Limine |
| Earlier preflight | The referenced key file is included in boot images under `/boot`, which is not encrypted |

So the root disk **is encrypted on disk, with automatic unlock from an embedded key**. It boots without a passphrase, which can look like no encryption. It gives little protection against someone who has a copy of the whole VM disk or backup, because the key travels with it. The `/boot` partition is not encrypted.

Installer logs show the disk was encrypted during installation, and the `sudo` log shows passwordless login was set up afterwards. **Open:** whether the user intended to choose encryption. Nothing was changed.

```bash
lsblk -o NAME,TYPE,FSTYPE,SIZE,MOUNTPOINTS
sudo cryptsetup status root
sudo cryptsetup isLuks /dev/sda2 && echo LUKS
```

Do not print key files, `--dump-volume-key` output or the full kernel command line.

## Timeline

This is the summary. The order of steps 4 to 6 is confirmed by logs in the [install reconstruction](install-reconstruction.md#original-setup).

1. **Fresh Omarchy VM** created on Proxmox. Reported. ISO version and settings unknown.
2. **Dedicated accounts:** a new Gmail account and the GitHub account `elgertme`, used only for this VM. Reported; `gh` login verified.
3. **Network:** placed on an isolated VNet. Reported, not verified.
4. **T3 Code and Claude** installed by hand, before the relay was set up. Reported. Observed now: T3 Code 0.1.17 as an AppImage, and the `claude-code` package (2.1.357-1).
5. **Git and GitHub sign-in.** The user reports being logged in. See [below](#git-and-github).
6. **Project and private repo** `elgertme/omarchy-ai-dev` created. Observed.
7. **Preflight** of the T3 server, relay and boot setup. Observed; see [persistent service](persistent-service.md#preflight-before-migration).
8. **Linger enabled.** Observed.
9. **Migration by hand:** desktop Local Environment turned off, then `t3 service install`. Reported, result verified.
10. **Reboot test** passed. The user confirms no console input or password was needed.
11. **Desktop app opened by hand** afterwards and it starts. Reported. Its connection to this project as a client is **not verified**, and it was not running when these notes were written.
12. A **Proxmox backup** was taken before the migration. Reported; restoring it is untested.

## Commands

### Packages and updates

Prefer Omarchy's native commands.

```bash
omarchy pkg add <package>
omarchy update
```

Logs show `nano` and `github-cli` added this way, plus `claude-code`.

### Git and GitHub

Recommended steps. The exact commands used originally are **not verified**.

```bash
git config --global user.name "<name>"
git config --global user.email "<GitHub noreply address>"
gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
gh api user --jq .login   # expect elgertme
```

Observed: `gh` uses HTTPS, and Git's credential helper for GitHub is `gh auth git-credential`, the setting `gh auth setup-git` creates.

### Project and private repository

As run for this project, from its root:

```bash
gh repo create elgertme/omarchy-ai-dev --private --source=. --remote=origin --push
```

### Persistent T3 service

```bash
sudo loginctl enable-linger "$(id -un)"
# Turn off Settings → Connections → Local environment in the desktop app, then:
t3 service install --base-dir "$HOME/.t3"
t3 service status
```

The first step is safe to run over the relay. The rest must be done at the console; follow [persistent service](persistent-service.md), which also covers rollback.

## Remaining tests

- [ ] Guest agent answers from the Proxmox host
- [ ] Manual idle test (over 5 minutes) and settings after a reboot
- [ ] Desktop app connects to this server and opens the project as a client
- [ ] Cold stop and start from Proxmox
- [ ] Remove the installer ISO
- [ ] Restore the Proxmox backup to a separate VM, without connecting it to the relay at the same time
- [ ] Rebuild from these notes

## Interview checklist

Do not paste passwords, tokens, keys, pairing codes or links.

- [ ] **ISO:** Omarchy version and file name; where it came from
- [ ] **Proxmox:** VE version, machine type, BIOS or UEFI, CPU type, disk bus, storage and thin provisioning, network device and VNet, guest agent, start at host boot
- [ ] **First boot:** installer choices, especially disk encryption and passwordless login
- [ ] **T3 Code:** how it was installed and signed in, and how T3 Connect was set up
- [ ] **Claude:** how it was installed and authenticated
- [ ] **Packages:** what was added by hand, in what order, and any updates run
- [ ] **Network:** what "isolated" allows and blocks, both inbound (including SSH) and outbound, and how to test it
- [ ] **Backup:** type, schedule and where it is stored

### What logs could confirm later

Not collected yet. Shell history is left alone until the user agrees.

| Source | Could show | Care needed |
| --- | --- | --- |
| `/var/log/pacman.log` | Packages and updates, with dates | Low risk |
| File and package dates | Rough install order | Low risk |
| `journalctl` | Boots, services, logins | May hold names and addresses; summarize |
| T3 logs under `~/.t3/userdata/logs` | Service and relay events | May hold URLs and private content; summarize |
| Shell history | Exact commands | May hold secrets; needs consent and review |

Proxmox settings and network isolation cannot be confirmed from inside the VM alone.
