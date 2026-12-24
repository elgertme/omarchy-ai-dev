<img src="assets/icon.svg" width="64" height="64" alt="">

# omarchy-ai-dev

Set up a disposable [Omarchy](https://omarchy.org/) VM on Proxmox for AI development with [T3 Code](https://t3.codes) and Claude, reachable from your other devices.

You do the setup by hand (part A). One command then turns T3 Code into a background service that survives reboots (part B).

> [!WARNING]
> **The one-command step has never been run with `--apply`.** Take a snapshot first, and expect to troubleshoot.

## Before you start (Proxmox)

- A VM on a network that is **isolated** from anything you want to protect, with internet access.
- The Omarchy ISO attached, and **QEMU Guest Agent** enabled in the VM's Options.
- Another computer with an SSH key, its public key added to your GitHub account.
- Accounts: Google, GitHub, Claude and T3. Separate ones for the VM are a good idea.

Do **not** clone a VM that already runs T3: both would share one identity.

## A. Manual setup

Menus are opened with **Super + Space**. Do these in order.

1. **Install Omarchy.** Then remove the ISO (or boot from disk first) and reach the desktop.
2. **Hostname:** Setup → Network → Hostname. Give each VM its own name.
3. **SSH:** Setup → Security → SSHD. Choose to add the key from GitHub and enter your username. This turns off SSH password logins. From your other computer, check `ssh <user>@<hostname>`, then use it with Remote Omarchy.
4. **Passwordless sudo:** Setup → Security → Passwordless Sudo → **Permanently**.
5. **Sudoless Docker:** Setup → Security → Sudoless Docker. Do not reboot yet.
6. **Passwordless login:** Setup → Security → Passwordless Login → **Always**, then enter the disk passphrase.
7. **Reboot once** (`omarchy system reboot`). Type nothing at the console; check that the desktop comes up and SSH works.
8. **Claude Code:** Install → AI → CLI → Claude Code.
9. **T3 Code:** Install → AI → Desktop → T3 Code (Stable).
10. **Claude sign-in:** run `claude` in a terminal (**Super + Enter**) and authenticate.
11. **Browser:** sign in to Google, then sign in to GitHub and T3 with Google.
12. **T3 Code:** sign in inside the app.
13. **T3 Code:** Settings → Connections → **Local environment** → turn it off → **Restart and turn off**. The script never changes this for you.

> [!CAUTION]
> Steps 4 to 6 trade security for convenience. Any program running as you can become root, and anyone with a copy of the VM disk or backup can unlock and read it. Use them only on a disposable, isolated VM. SSH still requires your key.

## B. Run one command

In a terminal **on the VM's desktop** (not inside T3):

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/433b9a4d65006305f5b8d24484e433d8b170452b/install.sh && bash "$f" --apply --isolated-network-confirmed --update
```

`--isolated-network-confirmed` is your statement that the network is isolated.

To look first, which changes nothing:

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/433b9a4d65006305f5b8d24484e433d8b170452b/install.sh && less "$f" && bash "$f" --dry-run
```

It installs Git if missing, clones this repository to `~/source/omarchy-ai-dev` at a reviewed commit, and runs [`bootstrap.sh`](scripts/bootstrap.sh).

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

**It does not** install Claude Code or T3 Code, change the hostname, SSH, sudo, Docker, login or the Local environment setting, touch the network, or reboot.

## C. Check

1. From your phone or other computer, open T3 Code with the **same T3 account**, pick the VM and start a thread.
2. Reboot the VM (`omarchy system reboot`) and type nothing. The VM should reappear in T3, and SSH should work.
3. Leave **Local environment** off. The desktop app is now only a client.

Never paste pairing codes, sign-in links or tokens into chats or this repository.

## D. Optional: VM tuning

```bash
cd ~/source/omarchy-ai-dev
./scripts/configure-vm.sh    # report only
./scripts/configure-vm.sh --apply --isolated-network-confirmed --guest-agent --keep-awake --disable-sleep
```

Installs the QEMU guest agent, stops the idle screensaver and lock, and blocks suspend and hibernation.

## What has been tested

| Part | State |
| --- | --- |
| `install.sh` and `bootstrap.sh` dry runs | Run on an existing VM |
| `--apply`, including installing Git and `--update` | **Never run** |
| Part A as a whole on a fresh VM | Not verified here |
| Background service, relay, unattended reboot | Worked on one VM, set up by hand with `t3 service install` |
| `configure-vm.sh --apply` | Run once on that VM |

## For developers: clone by hand

```bash
git clone https://github.com/elgertme/omarchy-ai-dev.git
cd omarchy-ai-dev
less install.sh scripts/bootstrap.sh
./scripts/bootstrap.sh    # dry run
```

## Reference

- [Provisioning details](docs/provisioning.md): every option and how to undo changes
- [Persistent T3 Code server](docs/persistent-service.md): how the service works and how to roll back
- [Build notes](docs/build-notes.md) and [install reconstruction](docs/install-reconstruction.md): history of the first VM, not needed for a new one

No license file is included yet.

## Secrets

Never commit secrets, credentials, env files, logs or private keys. `.gitignore` covers common filenames only, so review changes before committing.
