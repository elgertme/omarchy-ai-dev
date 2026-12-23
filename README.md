<img src="assets/icon.svg" width="64" height="64" alt="">

# omarchy-ai-dev

Notes for a disposable Proxmox virtual machine running Omarchy, used for AI development with [T3 Code](https://t3.codes) and Claude.

## New VM

See [provisioning](docs/provisioning.md#getting-the-scripts-onto-the-vm) to clone a pinned commit and do a dry run. The scripts are drafts; `bootstrap.sh --apply` is untested.

## Documentation

- [Build notes](docs/build-notes.md): how the VM was built, what is verified and what is still unknown
- [Install reconstruction](docs/install-reconstruction.md): timeline of the original setup from local logs
- [Provisioning a new AI VM](docs/provisioning.md): draft scripts for a second VM
- [Persistent T3 Code server](docs/persistent-service.md): service migration, rollback and test results

## Environment

- **Disposable VM:** treat it as rebuildable. Keep anything worth saving in Git.
- **Network:** the VM is on an isolated VNet. This is as reported by the user and has not been verified from this project.
- **GitHub identity:** a dedicated account is used for this VM.

## Maintenance

Use Omarchy's native commands:

```sh
omarchy pkg add <package>   # install a package
omarchy update              # update the system
```

## Milestones

| Milestone | Status |
| --- | --- |
| [Persistent T3 Code service](docs/persistent-service.md) | Unattended reboot test passed; cold-start and desktop-client tests pending |
| Recovery tests | Pending, unverified |

## Secrets

Never commit secrets, credentials, env files, logs or private keys. `.gitignore` covers common filenames only, so review changes before committing.
