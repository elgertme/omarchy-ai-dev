# Persistent T3 Code server

Goal: the T3 server and its T3 Connect relay come back after an unattended reboot, with the desktop app still usable as a client.

**Status (2026-12-23): linger enabled. Migration and reboot tests are pending.**

## Verified preflight

Checked on T3 Code 0.1.17, before migration.

| Item | State |
| --- | --- |
| Server | Run by the desktop app, on loopback only |
| Background service | Not installed |
| Desktop autostart | None found, so **a reboot now is expected to cut the relay** |
| T3 Connect | Enabled, linked and connected |
| T3 home | `~/.t3` (identity and relay credential are under `userdata/`) |
| Disk unlock | Automatic unlock is configured; not reboot-tested. The key is stored in the boot image, so disk encryption gives little protection against a copy of the VM disk |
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

## Migration (manual, at the console)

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

## Tests (pending)

- [ ] Same environment and existing threads appear over the relay
- [ ] `claude` works and `gh auth status` succeeds from an agent turn
- [ ] Reboot with no console input; relay reconnects and `t3 service status` is healthy
- [ ] Cold stop and start, with the same result

## Notes

- Agents under the service may lack desktop (Wayland) access.
- Update the service with `t3 update`, separately from the desktop app.

Reference: [T3 Code background service](https://github.com/pingdotgg/t3code/blob/v0.1.17/docs/user/background-service.md)
