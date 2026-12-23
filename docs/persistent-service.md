# Persistent T3 Code server

Goal: the T3 server and its T3 Connect relay come back after an unattended reboot, with the desktop app still usable as a client.

**Status (2026-12-23): migrated to the background service; warm reboot test passed. Cold-start and desktop-client tests are pending.**

## Reboot test (2026-12-23): passed

One graceful reboot, scheduled from an agent turn:

```bash
sudo systemd-run --unit=omarchy-t3-reboot-test --on-active=20s /usr/bin/systemctl reboot
```

| Check | Result |
| --- | --- |
| New boot | Boot ID differs from the recorded baseline |
| `t3code.service` | Active and enabled, no restarts; started about 5 seconds after boot |
| Ownership and linger | Server and `cloudflared` are in the service control group; `Linger=yes` |
| T3 Connect | Tunnel connected (4 connections); the relay answered again |
| T3 MCP tools | Answered from an agent turn |
| Desktop | Local Environment still off; the desktop app did not start |
| Tools and project | `claude` runs, `gh` is signed in as `elgertme`, the project is listed |
| Console input | None: the user confirmed no console input or password |

The autologin session opened in the same second the service started, so this test does not show that linger alone would start the service. The installer ISO was still attached.

## Verified after migration

The user ran the migration by hand on 2026-12-23: turned off the desktop Local Environment, then ran `t3 service install --base-dir "$HOME/.t3"`. The automated checks below were run afterwards from an agent turn.

| Check | Result |
| --- | --- |
| `t3code.service` | Active and enabled, no restarts |
| Linger | `Linger=yes` |
| Server ownership | Server and `cloudflared` processes are in the `t3code.service` control group, listening on loopback |
| Desktop Local Environment | Off; no desktop app process was running at check time |
| T3 Connect | Tunnel connected (4 connections); the user reports the relay is reachable |
| T3 MCP tools | Answered from an agent turn |
| Environment identity | User reports the same environment ID; the ID and relay credential files were not rewritten by the migration |
| Existing project | Listed by the server; Git status and fetch work |
| Tools under the service | `claude` runs; `gh` is signed in as `elgertme` |

Commands used:

```bash
systemctl --user is-active t3code.service
systemctl --user is-enabled t3code.service
systemctl --user show t3code.service -p MainPID -p NRestarts -p ControlGroup
loginctl show-user "$(id -un)" -p Linger
ss -ltnp                      # server and cloudflared PIDs
cat /proc/<pid>/cgroup        # should name t3code.service
t3 service status
t3 status
t3 connect status             # output includes a relay URL; do not paste it here
gh api user --jq .login
```

## Preflight (before migration)

Checked on T3 Code 0.1.17.

| Item | State |
| --- | --- |
| Server | Run by the desktop app, on loopback only |
| Background service | Not installed |
| Desktop autostart | None found, so **a reboot now is expected to cut the relay** |
| T3 Connect | Enabled, linked and connected |
| T3 home | `~/.t3` (identity and relay credential are under `userdata/`) |
| Disk unlock | Automatic unlock is configured; not reboot-tested at the time. The key is stored in the boot image, so disk encryption gives little protection against a copy of the VM disk |
| Login | Autologin is configured |
| SSH | Server enabled; reaching it as a fallback is untested |

## Changes made

- `sudo loginctl enable-linger "$(id -un)"`, verified with `Linger=yes`.

Nothing else about T3, its settings or networking was changed.

## Before migrating

- [x] Proxmox backup (reported complete by the user)
- [ ] Remove the installer ISO from the VM
- [ ] Let running agent turns finish
- [ ] Have the Proxmox console open

## Migration (done 2026-12-23; kept for reference)

Do not run this over the relay or in a T3 terminal. Step 1 cuts both.

1. In the desktop app: **Settings → Connections → Local environment**, turn it off and choose **Restart and turn off**. This stops the server, agents, terminals and relay.
2. In a regular terminal, as your normal user (not root):

   ```bash
   t3 service install --base-dir "$HOME/.t3"
   t3 service status
   t3 status
   ```

3. Expect the service to be installed and running, and T3 Connect on. `t3 connect status` should report that other devices can reach the machine.
4. Reconnect the desktop app to this environment as a client, through your T3 account or `t3 pair`. Never paste a pairing code or link into chat or this repo.

Keep the same `~/.t3` and T3 account. Do **not** unlink, log out, re-link, delete `~/.t3` or run `t3 uninstall`; any of these can lose the environment identity or relay credential.

### If `t3` does not work with the local environment off

The installed `t3` is a wrapper that runs the CLI bundled in the desktop AppImage, so it is expected to keep working (untested). If it fails, install the standalone CLI of the same version with the [official installer](https://github.com/pingdotgg/t3code/blob/v0.1.17/docs/user/install.md#command-line), then repeat step 2:

```bash
curl -fsSL https://t3.codes/install.sh | T3CODE_VERSION=0.1.17 sh
```

This may replace the existing `t3` command.

### Roll back

If the service was installed, remove it first. The desktop app cannot run its own server while the service owns `~/.t3`.

```bash
t3 service uninstall
```

Then turn **Local environment** back on in the desktop app.

## Tests

- [x] Relay reachable with the same environment ID (user report)
- [x] `claude` and `gh` work from an agent turn
- [ ] Desktop app connected as a client (user opened it after the reboot; connection not verified)
- [x] Graceful reboot; relay reconnects and the service is healthy
- [x] Reboot needed no console input (user confirmed)
- [ ] Cold stop and start, with the same result

## Notes

- Agents under the service may lack desktop (Wayland) access.
- Update the service with `t3 update`, separately from the desktop app.

Reference: [T3 Code background service](https://github.com/pingdotgg/t3code/blob/v0.1.17/docs/user/background-service.md)
