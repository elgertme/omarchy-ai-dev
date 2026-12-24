<img src="assets/icon.svg" width="64" height="64" alt="">

# omarchy-ai-dev

Set up a disposable [Omarchy](https://omarchy.org/) VM on Proxmox for AI development with [T3 Code](https://t3.codes) and Claude, reachable from your other devices.

Start with Omarchy and a signed-in Claude Code (part A). One command then gets this repository and opens Claude Code with a setup skill that guides the rest (part B).

> [!WARNING]
> **Neither the full setup nor `--apply` has been run on a fresh VM.** Take a snapshot first, and expect to troubleshoot.

## Before you start (Proxmox)

- A VM on a network that is **isolated** from anything you want to protect, with internet access.
- The Omarchy ISO attached, and **QEMU Guest Agent** enabled in the VM's Options.
- Another computer with an SSH key, its public key added to your GitHub account.
- Accounts: Google, GitHub, Claude and T3. Separate ones for the VM are a good idea.

Do **not** clone a VM that already runs T3: both would share one identity.

## A. Prerequisites

Do these by hand, in order. Menus are opened with **Super + Space**.

1. **Install Omarchy.** Then remove the ISO (or boot from disk first) and reach the desktop.
2. **Hostname:** Setup → Network → Hostname. Give each VM its own name.
3. **SSH:** Setup → Security → SSHD. Choose to add the key from GitHub and enter your username. This turns off SSH password logins.
4. **Verify remote access:** from your other computer, `ssh <user>@<hostname>` must work.
5. **Claude Code:** Install → AI → CLI → Claude Code.
6. **Claude sign-in:** run `claude` in a terminal (**Super + Enter**) and authenticate.

## B. Start

In a terminal on the VM's desktop (**Super + Enter**):

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/main/start.sh && bash "$f"
```

[`start.sh`](start.sh):

1. Checks for Omarchy and a signed-in Claude Code, and stops with what is missing.
2. Clones this repository to `~/source/omarchy-ai-dev`, or fast-forwards a clean checkout there to `main`. It refuses, without overwriting, one with local changes, local commits or another origin. It installs Git first if missing.
3. Opens Claude Code in that folder and runs the `/omarchy-ai-dev` skill, in the ask-before-acting permission mode.

Trust the folder when Claude asks. The skill checks what is done, asks before each optional security change, gives you the commands that need your password, and waits while you sign in. After a reboot, run the same command again; it continues from the current state.

It covers: passwordless sudo, sudo-less Docker and passwordless login (each opt-in), the Tokyo Night theme with the built-in Omarchy wallpaper, T3 Code, one consolidated reboot, sign-ins, the background service, providers, and optional VM tuning and backups.

To preview, end the command with `bash "$f" --dry-run`: it checks the prerequisites and changes nothing.

> [!CAUTION]
> The three security options trade safety for convenience. Any program running as you can become root, and anyone with a copy of the VM disk or backup can unlock and read it. Use them only on a disposable, isolated VM. SSH still requires your key.

## C. Add providers in T3 Code

Do this after the background service is running, when the app (still with Local environment off) is connected to the VM. Open **Settings → Providers** for the VM and use **Add provider** if the one you want is not listed. Claude Code is the default choice here.

For Claude Code, optionally set **Launch arguments** to:

```text
--dangerously-skip-permissions
```

> [!CAUTION]
> This removes all permission prompts, in every thread using that provider, including threads set to a more restrictive mode. A mistaken command or a malicious instruction in a web page or repository then runs unreviewed, with passwordless sudo. Use it only on a disposable, isolated VM. Anthropic advises using it only without internet access, which this VM has. The scripts never set it.

See [providers](docs/providers.md) for Codex, GitHub Copilot CLI, Gemini CLI and Grok Build.

## D. Check

1. From your phone or other computer, open T3 Code with the **same T3 account**, pick the VM and start a thread.
2. Reboot the VM (`omarchy system reboot`) and type nothing. The VM should reappear in T3, and SSH should work.
3. Leave **Local environment** off. The desktop app is now only a client.

Never paste pairing codes, sign-in links or tokens into chats or this repository.

## E. Optional: VM tuning

```bash
cd ~/source/omarchy-ai-dev
./scripts/configure-vm.sh    # report only
./scripts/configure-vm.sh --apply --isolated-network-confirmed --guest-agent --keep-awake --disable-sleep
```

Installs the QEMU guest agent, stops the idle screensaver and lock, and blocks suspend and hibernation.

## F. Optional: file backups

The [Time Machine](https://github.com/jankeesvw/omarchy-time-machine) bar plugin schedules encrypted [restic](https://restic.net/) backups of your home folder and lets you browse and restore them. It adds file-level restore next to your Proxmox Backup Server VM backups; it does not replace them. Set it up by hand: [backup steps](docs/provisioning.md#optional-file-backups-time-machine). No script here installs or configures it.

## What has been tested

| Part | State |
| --- | --- |
| `install.sh` and `bootstrap.sh` dry runs | Run on an existing VM |
| Provider settings in part C and [providers](docs/providers.md) | Read from T3 0.1.17 and vendor documentation; **not tried** |
| `--apply`, including installing Git and `--update` | **Never run** |
| Parts A and B as a whole on a fresh VM | **Never run** |
| `start.sh` | Tested with a fake Claude Code and a local repository copy |
| The skill | Loads from a command argument; `check.sh` run on an existing VM; **its setup steps never followed** |
| Background service, relay, unattended reboot | Worked on one VM, set up by hand with `t3 service install` |
| `configure-vm.sh --apply` | Run once on that VM |
| File backups (part F) | Read from the plugin's source and documentation; **never installed or run** |

## Troubleshooting

Use these only if the command in part B does not work.

### Open the skill by hand

```bash
git clone https://github.com/elgertme/omarchy-ai-dev.git ~/source/omarchy-ai-dev
cd ~/source/omarchy-ai-dev
claude "/omarchy-ai-dev"
```

To have `/omarchy-ai-dev` in every folder:

```bash
mkdir -p ~/.claude/skills
ln -s ~/source/omarchy-ai-dev/.claude/skills/omarchy-ai-dev ~/.claude/skills/omarchy-ai-dev
```

If `start.sh` refuses a checkout, it names the reason. Keep your changes by moving the folder aside, or pass `--dir <another path>`.

### Set up without the skill

After part A, do these by hand:

1. **Optional security conveniences** (see the caution above), under Setup → Security, without rebooting yet: Passwordless Sudo → **Permanently**; Sudoless Docker; Passwordless Login → **Always**.
2. **Appearance:** `omarchy theme set "Tokyo Night"`, then `omarchy theme bg set ~/.local/state/omarchy/current/theme/backgrounds/omarchy.webp`.
3. **T3 Code:** Install → AI → Desktop → T3 Code (Stable).
4. **Reboot once** (`omarchy system reboot`). Type nothing; check the desktop and SSH.
5. **Browser:** sign in to Google, then sign in to GitHub and T3 with Google.
6. **T3 Code:** sign in inside the app.
7. **T3 Code:** Settings → Connections → **Local environment** → turn it off → **Restart and turn off**. No script changes this.

Then run the one command.

### Post-setup installer

In a terminal **on the VM's desktop** (not inside T3):

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/main/install.sh && bash "$f" --apply --isolated-network-confirmed --update
```

`--isolated-network-confirmed` is your statement that the network is isolated.

To look first, which changes nothing:

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/main/install.sh && less "$f" && bash "$f" --dry-run
```

It installs Git if missing, clones this repository to `~/source/omarchy-ai-dev` at the latest `main`, and runs [`bootstrap.sh`](scripts/bootstrap.sh). You run whatever `main` holds at that moment, so read it first if that matters to you. GitHub may serve a just-pushed change a few minutes late.

**Pinned run or rollback:** add `--ref <40-character commit>` to use an earlier commit from `main`, for example `--ref 31071e7e712c37dcf45df5f66120695679866e9e` (the post-setup script as first published in this form). This changes which script runs; it does not undo what an earlier run did.

### What it does, in order

| # | Script | You |
| --- | --- | --- |
| 1 | Checks the VM and the manual steps. Stops and lists anything missing, and checks that Claude is signed in | Finish what is listed, rerun |
| 2 | Asks before changing anything (and once more if Omarchy is not 4.6.x) | Type `yes` |
| 3 | With `--update`: runs `omarchy update -y`. It never reboots; it stops if the kernel was replaced | Reboot if told, run the printed command |
| 4 | Sets the Git name and email, only if missing | Enter them (the email is stored in commits) |
| 5 | Installs GitHub CLI and signs in, only if needed; sets Git to use it | Expected username and one-time code |
| 6 | Enables lingering | |
| 7 | Runs `t3 up --connect`: installs the background service and remote access | Type `yes`; T3 sign-in if asked |
| 8 | Checks the service is active and enabled and T3 Connect is reachable | |

`--skip-github` leaves out steps 4 and 5. It is safe to rerun.

**It does not** install Claude Code or T3 Code, change the hostname, SSH, sudo, Docker, login, appearance or the Local environment setting, touch the network, or reboot (`--update` may ask you to).

### Read or test the scripts

```bash
cd ~/source/omarchy-ai-dev
less start.sh install.sh scripts/bootstrap.sh
./scripts/bootstrap.sh     # dry run
./tests/start.test.sh      # start.sh against fakes, in a temporary HOME
```

## Reference

- [Providers](docs/providers.md): agent CLIs in T3 Code and their permission settings
- [Provisioning details](docs/provisioning.md): every option and how to undo changes
- [Persistent T3 Code server](docs/persistent-service.md): how the service works and how to roll back
- [Build notes](docs/build-notes.md) and [install reconstruction](docs/install-reconstruction.md): history of the first VM, not needed for a new one

No license file is included yet.

## Secrets

Never commit secrets, credentials, env files, logs or private keys. `.gitignore` covers common filenames only, so review changes before committing.
