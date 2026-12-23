# Install reconstruction

What local records show about the original setup of `vm-o1`, gathered read-only on 2026-12-23. All times are that day, local (UTC−7). See [build notes](build-notes.md) for the overview.

## Sources and confidence

| Code | Source |
| --- | --- |
| **I** | Omarchy installer logs and timing file |
| **P** | `/var/log/pacman.log` |
| **S** | `sudo` entries in the system journal |
| **F** | File creation or change times |
| **J** | Boot list and service starts in the journal |
| **H** | Shell history, filtered to setup commands |

**High**: a direct record of the action. **Medium**: inferred from matching records. History has no timestamps and its order does not reliably follow time, so it shows that a command was entered, not when or whether it worked. File times only show the latest creation or change.

## Original setup

| Time | Step | Evidence | Confidence |
| --- | --- | --- | --- |
| Before install | Root image packages prepared (895 installs, dated the day before). Part of the ISO, not a manual step | P | Medium |
| 14:58:37–14:59:00 | Omarchy installed to disk. ISO build 2026.12.22, installed version 4.6.2 | I | High |
| 14:58:49 | **Installer encrypted `/dev/sda2` with LUKS2** | I | High |
| 14:59:00 | Autologin configured by the installer | F, I | Medium |
| 14:59 | First boot | J | High |
| 15:00 | SSH server set up, with an authorized key. Matches `omarchy-setup-security-sshd` | S, F | Medium |
| 15:04 | System update; 6 packages upgraded, including the kernel | P, S, H (`omarchy update`) | High |
| 15:05 | **Permanent passwordless sudo** turned on (`omarchy-sudo-passwordless`) | S, F | High |
| 15:06:03 | Claude Code installed (package `claude-code`) | P | High |
| 15:06:44–49 | T3 Code AppImage installed and launched. Matches Omarchy's T3 Code installer | F, J | Medium |
| 15:13 | Reboot | S, J | High |
| 15:14 | **Passwordless login** set up (`omarchy-setup-security-passwordless-login`), which added automatic disk unlock | S, F | High |
| 15:15 | SSH setup run again; authorized keys changed | S, F | High for the run, unknown why |
| 15:19 | `nano` installed | P, H (`omarchy pkg add nano`) | High |
| 15:23 | System update, then reboot | S, J | High |
| 15:33–15:34 | T3 account sign-in and T3 Connect (relay) set up | F | Medium |
| 15:47, 15:55 | Reboots | S, J | High |
| 15:57 | T3 desktop app opened | J | High |
| 16:00 | `github-cli` installed, then an update check | P, S, H (`omarchy pkg add github-cli`) | High |
| about 16:05 | GitHub sign-in and Git configuration | F, H | Medium |

Commands found in history, values removed:

```bash
omarchy update
claude
omarchy pkg add nano
omarchy pkg add github-cli
omarchy pkg add git
gh auth login --hostname github.com --git-protocol https --web
git config --global user.name <name>
git config --global user.email <address>
git config --global init.defaultBranch main
gh auth status
```

`gh auth setup-git` was **not** found. Git does use `gh` as its credential helper, which `gh auth login` can set up by itself.

## Later changes (project work, not original setup)

| Time | Change |
| --- | --- |
| 16:07 | Project and private repo created |
| 16:17 | Linger enabled |
| 16:20 | Migrated to `t3code.service` |
| 16:23–16:24 | Reboot test |

## Disk encryption: what this settles

The installer encrypted the disk. About 16 minutes later, passwordless login was set up, which stores an unlock key in the boot image. That explains a disk that is encrypted but never asks for a passphrase. Whether the user meant to choose encryption at installation is still a question.

Together, the embedded key, permanent passwordless sudo and an enabled SSH server make this VM convenient and lightly protected: treat its disk and backups as sensitive.

## What the records do not show

- Installer answers beyond the results above
- Proxmox settings, VNet rules, backup and ISO handling. The guest only shows a QEMU i440FX machine with BIOS firmware
- Whether menu entries or typed commands started the installers
- How Claude and T3 were signed in, and which T3 release channel was chosen
- Which SSH key was added, and from where
- Creation of the Gmail and GitHub accounts
- Anything done in graphical settings or a browser

Not read: browser data, Claude or T3 conversations, credentials, key files and other private configuration contents.

## Questions

1. Did you choose disk encryption in the installer, or accept the default?
2. Did you turn on SSH, passwordless sudo and passwordless login yourself, and do you want to keep all three?
3. Why was SSH setup run a second time, and where does the authorized key come from?
4. Did you install Claude Code and T3 Code from the Omarchy menu? Which T3 channel?
5. How did you sign in to Claude and to T3, and turn on T3 Connect?
6. Proxmox: version, VM settings, storage, VNet rules, backup location and schedule?
