---
name: omarchy-ai-dev
description: Finish setting up a disposable Omarchy VM for AI development after Claude Code is installed and signed in - optional security conveniences, Tokyo Night appearance, T3 Code desktop, background service, provider settings and optional backups. Run it with /omarchy-ai-dev.
disable-model-invocation: true
---

# Omarchy AI Dev setup

Guide the user through the remaining setup of this VM. The repository root is the directory three levels above this file (normally `~/source/omarchy-ai-dev`); run repository commands from there.

## Rules

- **Check first, always.** Run `bash .claude/skills/omarchy-ai-dev/check.sh` (read-only) at the start and after each step. Skip what is already done. This makes the skill safe to run again, including after a reboot.
- **Never run a setup command without its explicit argument.** `omarchy sudo passwordless` and passwordless login with no argument *disable* the feature if it is on.
- **Security changes are opt-in, one at a time.** Explain the risk, then ask. No answer, or a general "set it all up", is not consent for them. Never disable or undo one unasked.
- **The user runs anything that needs a password or a prompt**, in their own terminal (**Super + Enter**, or SSH). Your shell has no terminal, so these would fail. Give one command, wait, then verify. Never ask for passwords, passphrases, codes or tokens in chat.
- **Never toggle T3 Code's Local environment setting**, edit T3's settings files, or reboot the machine. The user does those.
- **Never print** `/var/lib/omarchy/passwordless-login` in full, `t3 pair`, `t3 connect` output, or key files.
- Stop on any error or unexpected state, report it, and do not work around it with custom commands.
- If the check shows a command as `missing` or under a different name, read [commands.md](commands.md).

Stop early and say so if this is not a VM the user considers disposable and isolated from networks they want to protect.

## Steps

### 0. Confirm the prerequisites

The user has installed Omarchy, set the hostname, enabled SSH with their GitHub public key, **verified login from another computer**, and installed and signed in to Claude Code. Ask them to confirm the remote login; the check cannot. If hostname or SSH is missing, walk them through part A of `README.md` before continuing.

### 1. Security conveniences (each optional)

Say this first: these make any program running as the user, including an agent, able to become root, and let anyone with a copy of the VM disk or backup unlock it.

Offer in this order, skipping what is active. Commands for Omarchy 4.6.2 (other names: [commands.md](commands.md)):

| Feature | Command for the user |
| --- | --- |
| Passwordless sudo, permanent | `omarchy sudo passwordless permanent` |
| Sudo-less Docker (root-equivalent) | `OMARCHY_DEFER_REBOOT=1 omarchy setup security sudoless docker` |
| Passwordless login, always (LUKS disk only; asks for the disk passphrase) | `omarchy setup security passwordless login always` |

Do **not** reboot after any of these. `OMARCHY_DEFER_REBOOT=1` suppresses the Docker command's reboot question; if it still asks, answer No.

### 2. Appearance (the user's standard defaults)

Built-in **Tokyo Night** theme with its built-in **Omarchy** wallpaper. No password needed. If the check does not already show both, say what will change, then run these in order from a desktop session (not SSH):

```bash
omarchy theme set "Tokyo Night"
omarchy theme bg set "$HOME/.local/state/omarchy/current/theme/backgrounds/omarchy.webp"
```

Set the wallpaper even if the theme was already right: Omarchy remembers the last one per theme. Verify with the check ("Built-in Omarchy wallpaper: yes"). Details: [appearance.md](appearance.md).

### 3. T3 Code desktop

If not installed, the user runs this on the desktop (it opens the app):

```bash
omarchy install ai t3 code stable
```

### 4. System update (optional, before the one reboot)

Ask. If yes, the user runs `omarchy update -y`. It does not reboot.

### 5. Reboot once

If step 1 changed Docker or login, the update replaced the kernel, or "Reboot required" is yes: ask the user to run `omarchy system reboot`, type nothing at the console, then run the start command from part B of `README.md` again. Otherwise skip.

After the reboot, have them confirm the desktop came up and SSH still works.

### 6. Browser and app sign-ins (the user does these)

1. In the browser: sign in to Google.
2. Sign in to GitHub and to T3 with Google.
3. Open T3 Code and sign in inside the app.
4. **Settings → Connections → Local environment** → off → **Restart and turn off**.

Wait for each to be confirmed. The check verifies only the last one.

### 7. Background service

Preview from your shell, which changes nothing:

```bash
./scripts/bootstrap.sh
```

Then the user runs this in a terminal on the desktop, **not inside T3**, and answers its prompts:

```bash
cd ~/source/omarchy-ai-dev && ./scripts/bootstrap.sh --apply --isolated-network-confirmed
```

`--isolated-network-confirmed` is the user's statement that the network is isolated; ask before giving them the command. It sets Git identity and GitHub sign-in if missing, enables lingering, runs `t3 up --connect` and verifies it. If this checkout is unusable, use the installer fallback in `README.md`.

Verify with the check: service active, lingering yes. Then the user opens T3 Code on another device with the same account and starts a thread.

### 8. Providers

Walk through [docs/providers.md](../../../docs/providers.md) in **Settings → Providers**. Claude Code is the default. `--dangerously-skip-permissions` as a launch argument is a separate opt-in: state its caution from that page first.

### 9. Optional extras

Offer, do not assume:

- VM settings (guest agent, no idle lock, no suspend): `./scripts/configure-vm.sh` reports; applying it is in `README.md` and runs in the user's terminal.
- File backups with Time Machine and restic: follow [docs/provisioning.md](../../../docs/provisioning.md#optional-file-backups-time-machine).

### 10. Finish

Run the check once more. Report what was done, what was skipped, and these tests the user still owns: a reboot with no console input (T3 reappears, SSH works), use from another device, and a restore test if backups were set up.
