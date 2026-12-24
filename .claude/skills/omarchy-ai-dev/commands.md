# Omarchy commands used by the skill

Verified by reading the installed Omarchy 4.6.2-1 scripts, which match tag `v4.6.2` of [omacom/omarchy](https://github.com/omacom/omarchy) (`ce72105`). **The changing commands were not run by these checks.**

| Purpose | Omarchy 4.6.2 | Upstream development branch `quattro` (`60218e8`, unreleased) | Read-only status |
| --- | --- | --- | --- |
| Hostname | `omarchy setup hostname <name>` | same | `uname -n` |
| SSH with GitHub keys | `omarchy setup security sshd --gh-keys <user>` | `omarchy security sshd --gh-keys <user>` | `systemctl is-active sshd` |
| Passwordless sudo | `omarchy sudo passwordless permanent` | `omarchy security passwordless sudo permanent` | add `--active` |
| Sudo-less Docker | `omarchy setup security sudoless docker` | `omarchy security sudoless docker` | 4.6.2: `id -nG`; newer: `--active` |
| Passwordless login | `omarchy setup security passwordless login always` | `omarchy security passwordless login always` | add `--active` |
| Claude Code | `omarchy install ai cli claude` | same | `claude auth status` |
| T3 Code desktop | `omarchy install ai t3 code stable` | same | AppImage in `~/.local/share/t3code/` |
| Theme | `omarchy theme set "Tokyo Night"` | same | `omarchy theme current` |
| Wallpaper | `omarchy theme bg set <file>` | same | `omarchy theme bg current` |
| Reboot | `omarchy system reboot` | same | |

On a release other than 4.6.x, confirm names with `omarchy commands --all` before using them, and read the script (`command -v <omarchy-...>`) if its arguments differ.

## Behavior to know

- Passwordless sudo and passwordless login **toggle** when run without an argument.
- Sudo-less Docker asks to reboot when done. `OMARCHY_DEFER_REBOOT=1` skips that question; it is an internal Omarchy variable and may change.
- Disable, if the user asks: `omarchy sudo passwordless --disable`, `omarchy remove security sudoless docker`, `omarchy setup security passwordless login --disable`.

## No native command

Omarchy has none for these, so they stay manual or in this repository's scripts: turning off T3's Local environment, T3 sign-in and provider settings, installing the T3 background service (`t3 up --connect`), blocking system sleep for everything (see `scripts/configure-vm.sh`), and installing this skill.
