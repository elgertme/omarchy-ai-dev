<img src="assets/icon.svg" width="64" height="64" alt="">

# omarchy-ai-dev

Set up a disposable [Omarchy](https://omarchy.org/) virtual machine on Proxmox for AI development with [T3 Code](https://t3.codes) and Claude, reachable from your other devices.

> [!WARNING]
> **The setup script (`bootstrap.sh --apply`) has never been run on a fresh VM.** The steps below follow the script's code. Take a snapshot first, and expect to troubleshoot. The second script (VM settings) has been run once, on an existing VM.

**You need:** a Proxmox host, the Omarchy installer ISO, a GitHub account, a Claude account and a T3 account. A separate identity for the VM is a good idea.

Follow the steps in order.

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

## 3. Download the scripts (in a terminal on the VM)

Open a terminal with **Super + Enter**. The repository is public, so no GitHub sign-in is needed. Git comes with Omarchy; if it is missing, run `omarchy pkg add git`.

```bash
git clone https://github.com/elgertme/omarchy-ai-dev.git
cd omarchy-ai-dev
git checkout --detach 3c59eab635b9c4cc858bf61eb2e0758ee840d738
less scripts/bootstrap.sh scripts/configure-vm.sh
```

The checkout pins the reviewed scripts. Keep following **this page on GitHub**: the pinned copy has older docs. Press `q` to leave `less`, and `:n` for the next file.

## 4. Run the setup script (same terminal)

First a dry run, which changes nothing:

```bash
./scripts/bootstrap.sh
```

Then choose **one** of these. Use the first if the VM should come back after a reboot with nobody at the console:

```bash
# Unattended: passwordless sudo and automatic disk unlock
./scripts/bootstrap.sh --apply --isolated-network-confirmed --enable-passwordless-sudo --enable-auto-unlock
```

```bash
# Safer: you type your password for sudo, and the disk passphrase at every boot
./scripts/bootstrap.sh --apply --isolated-network-confirmed
```

> [!CAUTION]
> Passwordless sudo lets anything running as your user, including an AI agent, become root. Automatic unlock stores the disk key in the boot partition, so anyone with a copy of the VM disk or backup can read it. Use them only on a disposable, isolated VM.

Other options: `--update` updates the system first (decline any reboot offer), and `--skip-github` leaves out Git and GitHub.

### What you will be asked

| Prompt | What to do |
| --- | --- |
| "Set up this VM…?" and later "Continue?" | Type `yes` |
| Git author name and email | Use the VM identity. The email is stored in commits; a GitHub noreply address keeps yours private |
| Expected GitHub username | The account you are about to sign in to |
| GitHub sign-in | Copy the one-time code, finish in the browser, and check it is the right account |
| Your password | For `sudo`, when asked |
| "Enable passwordless sudo permanently?" (with that option) | **Yes**, if you accept the caution above |
| "Enable passwordless login (always)?" (with that option) | **Yes**, then enter the **disk encryption** passphrase |
| Claude sign-in | Finish in the browser |

### The one manual stop

The script installs T3 Code, then stops with `MANUAL CHECKPOINT`:

1. Open **T3 Code** from the Omarchy menu (**Super + Space**). Follow any welcome screens.
2. Go to **Settings → Connections → Local environment**, turn it off and choose **Restart and turn off**.
3. Back in the terminal, **run the same command again**, with the same options.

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
cd ~/omarchy-ai-dev    # or wherever you cloned it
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
./scripts/bootstrap.sh         # "T3 server owner: service", "Linger: yes"
./scripts/configure-vm.sh      # agent active, stay awake, sleep blocked
```

5. On the Proxmox host, `qm agent <vmid> ping` should succeed.
6. Leave the VM idle for more than 5 minutes. No screensaver or lock should appear.

Then take a new snapshot or backup, and treat it as sensitive.

## What has been tested

| Part | State |
| --- | --- |
| `bootstrap.sh` dry run | Run on an existing VM |
| `bootstrap.sh --apply` | **Never run** |
| Background service, relay, unattended reboot | Worked on one VM, set up **by hand** |
| `configure-vm.sh --apply` | Run once on that VM; settings held after a shutdown and start |
| Manual idle test, restore from backup | Not done |

## Reference

- [Provisioning details](docs/provisioning.md): every option and how to undo changes
- [Persistent T3 Code server](docs/persistent-service.md): how the service works and how to roll back
- [Build notes](docs/build-notes.md) and [install reconstruction](docs/install-reconstruction.md): history of the first VM, not needed for a new one

No license file is included yet.

## Secrets

Never commit secrets, credentials, env files, logs or private keys. `.gitignore` covers common filenames only, so review changes before committing.
