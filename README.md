<img src="assets/icon.svg" width="64" height="64" alt="">

# omarchy-ai-dev

Set up a disposable [Omarchy](https://omarchy.org/) virtual machine on Proxmox for AI development with [T3 Code](https://t3.codes) and Claude, reachable from your other devices.

> [!WARNING]
> **The setup script (`bootstrap.sh --apply`) has never been run on a fresh VM.** The steps below follow the script's code. Take a snapshot first, and expect to troubleshoot. The second script (VM settings) has been run once, on an existing VM.

**You need:** a Proxmox host, the Omarchy installer ISO, a GitHub account, a Claude account and a T3 account. A separate identity for the VM is a good idea.

Follow the steps in order. Before testing, read [`install.sh`](install.sh), [`scripts/bootstrap.sh`](scripts/bootstrap.sh) and the [inventory of what it does](#what-bootstrapsh-does-and-does-not-do).

## 1. Create the VM (in Proxmox)

1. Put the VM on a network that is **isolated** from anything you want to protect, with internet access. The scripts cannot check this.
2. Attach the Omarchy ISO.
3. In **Options**, enable **QEMU Guest Agent**.
4. For reference, the tested VM has 7 vCPUs, 16 GB RAM and a 300 GB disk, with Proxmox's default BIOS and machine type, and Omarchy 4.6.2.

Install fresh. Do **not** clone a VM that already runs T3: both would share one identity.

## 2. Install Omarchy (at the Proxmox console)

1. Start the VM and follow the installer: pick the disk and create your user.
2. If the disk is encrypted, keep the passphrase safe. You need it at each boot, and again in step 4.
3. Remove the ISO, or put the disk first in the boot order.
4. Boot to the desktop.
5. Optional: sign in to the browser with the VM's own identity (Google or any other). The scripts don't need it, but it makes later browser sign-ins easier.
6. Take a snapshot.

**No reboot is needed before continuing.** Reboot now only if you want to check that the fresh install boots.

## 3. Run the installer (in a terminal on the VM)

Open a terminal with **Super + Enter** and paste **one** command. No Git setup or GitHub sign-in is needed first.

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/1840d0f056837e396dbba99d7d64206b7ae58716/install.sh && bash "$f" --apply --isolated-network-confirmed --update
```

`--isolated-network-confirmed` is your statement that you did step 1. The command downloads [`install.sh`](install.sh) from a fixed commit to a temporary file and runs it. It installs Git if missing, clones this repository to `~/source/omarchy-ai-dev` at a reviewed commit, and runs [`bootstrap.sh`](scripts/bootstrap.sh).

**To look first**, run this instead. It changes nothing on the system:

```bash
f=$(mktemp) && curl -fsSLo "$f" https://raw.githubusercontent.com/elgertme/omarchy-ai-dev/1840d0f056837e396dbba99d7d64206b7ae58716/install.sh && less "$f" && bash "$f" --dry-run --update
```

The installer asks two questions, both **No** unless you type `y`:

| Question | Answering yes |
| --- | --- |
| Passwordless sudo? | Anything running as your user, including an AI agent, can become root |
| Unlock the disk automatically at boot? | The disk key goes into the boot partition, so copies of the VM disk or backup can be read |

Say yes to **both** if the VM must come back after a reboot with nobody at the console, and only on a disposable, isolated VM.

`--update` runs the system update first; leave it off to skip it. If the update replaces the running kernel, the script stops: run `omarchy system reboot`, then run the command it prints. `--skip-github` leaves out Git and GitHub.

## 4. Answer the prompts

| Prompt | What to do |
| --- | --- |
| "Set up this VM…?" and later "Continue?" | Type `yes` |
| "Passwordless sudo?" and "Unlock the disk…?" | See step 3 |
| Git author name and email | Use the VM identity. The email is stored in commits; a GitHub noreply address keeps yours private |
| Expected GitHub username | The account you are about to sign in to |
| GitHub sign-in | Copy the one-time code, finish in the browser, and check it is the right account |
| Your password | For `sudo`, when asked |
| "Enable passwordless sudo permanently?" (with that option) | **Yes**, if you accept the caution above |
| "Enable passwordless login (always)?" (with that option) | **Yes**, then enter the **disk encryption** passphrase |
| Claude sign-in | Finish in the browser |

### The T3 Code checkpoint

The script installs T3 Code, then stops with `MANUAL CHECKPOINT`:

1. Open **T3 Code** from the Omarchy menu (**Super + Space**). Follow any welcome screens.
2. Go to **Settings → Connections → Local environment**, turn it off and choose **Restart and turn off**.
3. Back in the terminal, **run the command the installer printed** after "continue with".

This hands the server from the desktop app to a background service that runs without it. On the second run, the script turns on lingering and runs `t3 up --connect`: sign in to your **T3 account** in the browser and allow remote access (T3 Connect).

It is done when it prints `OK: service active and enabled, linger on, T3 Connect reachable.`

## 5. Connect

1. On your phone or other computer, open T3 Code and sign in to the **same T3 account**. The VM should appear.
2. On the VM, you can reopen T3 Code and connect the same way. It is now only a client; leave **Local environment** off.
3. Start a thread and check that Claude answers.

Never paste pairing codes, sign-in links or tokens into chats or this repository.

## 6. Keep the VM awake and add the guest agent

Once remote access works, in a terminal:

```bash
cd ~/source/omarchy-ai-dev
./scripts/configure-vm.sh    # report only
./scripts/configure-vm.sh --apply --isolated-network-confirmed --guest-agent --keep-awake --disable-sleep
```

This installs the QEMU guest agent, stops the idle screensaver and lock (and so screen blanking), and blocks suspend and hibernation.

## 7. Reboot test

1. In the Proxmox console, run `omarchy system reboot`.
2. With automatic unlock, **type nothing**. Without it, enter the disk passphrase; the service starts only after that.
3. Connect from your other device.
4. On the VM, check:

```bash
cd ~/source/omarchy-ai-dev
./scripts/bootstrap.sh         # "T3 server owner: service", "Linger: yes"
./scripts/configure-vm.sh      # agent active, stay awake, sleep blocked
```

5. On the Proxmox host, `qm agent <vmid> ping` should succeed.
6. Leave the VM idle for more than 5 minutes. No screensaver or lock should appear.

Then take a new snapshot or backup, and treat it as sensitive.

## What `bootstrap.sh` does and does not do

With `--apply`, in this order:

| # | The script | Flag | You |
| --- | --- | --- | --- |
| 1 | Checks for a KVM guest, Omarchy, a local terminal outside T3, and your network confirmation | `--isolated-network-confirmed` | Type `yes`; once more if Omarchy is not 4.6.x |
| 2 | Runs `omarchy update -y`, then stops if the kernel was replaced. It never reboots | `--update` | `sudo` password if asked; reboot and rerun if told to |
| 3 | Sets the Git name and email if missing (`omarchy setup git`) | on unless `--skip-github` | Enter name and email |
| 4 | Installs GitHub CLI, signs in, checks the account, runs `gh auth setup-git` | on unless `--skip-github` | Expected username; browser sign-in with one-time code |
| 5 | `omarchy sudo passwordless permanent` | `--enable-passwordless-sudo` | Confirm; `sudo` password |
| 6 | `omarchy setup security passwordless login always`, on encrypted disks | `--enable-auto-unlock` | Confirm; disk passphrase |
| 7 | Installs Claude Code and starts `claude auth login` | always | Browser sign-in |
| 8 | Installs T3 Code (latest stable) without opening it | always | |
| 9 | Stops until the desktop's local server is off | always | Open T3 Code, turn **Local environment** off, rerun |
| 10 | Enables lingering | always | `sudo` password if asked |
| 11 | Runs `t3 up --connect` to install the background service and remote access | always | Type `yes`; T3 browser sign-in |
| 12 | Checks that the service is active and enabled and T3 Connect is reachable | always | |

Anything already in place is kept, so it is meant to be safe to rerun. Each run asks for the confirmations and GitHub username again.

**It does not:** create or configure the Proxmox VM, isolate the network, install Omarchy, remove the ISO, take snapshots or backups, create accounts, sign in to your browser, connect your other devices, set up an SSH server, update firmware, or reboot.

**Done by the second script, [`configure-vm.sh`](scripts/configure-vm.sh):** guest agent, no idle screensaver or lock, no suspend or hibernation.

## What has been tested

| Part | State |
| --- | --- |
| `install.sh` and `bootstrap.sh` dry runs | Run on an existing VM |
| `install.sh --apply`, including installing Git | **Never run** |
| `bootstrap.sh --apply`, including `--update` | **Never run** |
| Background service, relay, unattended reboot | Worked on one VM, set up **by hand** |
| `configure-vm.sh --apply` | Run once on that VM; settings held after a shutdown and start |
| Manual idle test, restore from backup | Not done |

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
