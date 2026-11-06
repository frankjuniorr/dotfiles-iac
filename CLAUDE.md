# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Purpose

Auxiliary IaC project that creates and manages Proxmox test VMs (Ubuntu, Arch Linux, and Omarchy) for the `dotfiles` project. Automates the full VM lifecycle: ISO download → VM creation → post-install template/clone → start/shutdown/destroy.

## Commands

```bash
# Primary interface via just. Running `just` alone lists all commands.
# The OS argument is optional: if omitted, an interactive `gum` menu asks for it.
just create omarchy        # create VM (ISO download + qm setup)
just post-install omarchy  # convert to template (if not yet) + clone + start the clone
just bootstrap ubuntu      # (ubuntu only) passwordless sudo + 1Password SSH key, via qemu-guest-agent
just start omarchy
just shutdown omarchy      # graceful shutdown (force stop only as fallback)
just destroy omarchy       # asks for confirmation via gum
just plugin on|off         # also interactive when the argument is omitted

# Direct ansible (when debugging)
ansible-playbook main.yaml -i hosts.yaml \
  --extra-vars "os_type_list=['omarchy']" \
  --tags "create"

# Setup
just install-hooks
ansible-galaxy collection install -r requirements.yaml
```

Valid tags: `create`, `post-install`, `bootstrap`, `start`, `shutdown`, `destroy`
Valid OS values: `ubuntu`, `arch`, `omarchy`

## Architecture

`main.yaml` is the single playbook. It parses `os_type_list` (YAML string passed as extra-var) into a list and loops over it, delegating to one of five roles per tag.

**Variable loading**: Each role's `main.yaml` starts with `include_vars: file: "group_vars/{{ os }}.yaml"` — there is no inventory group; vars are loaded dynamically per-OS at role execution time. OS-specific config lives in `group_vars/ubuntu.yaml`, `group_vars/arch.yaml`, and `group_vars/omarchy.yaml`.

**VM IDs**:
- Ubuntu: template `920` → VM `921`
- Arch: template `900` → VM `901`
- Omarchy: template `910` → VM `911`

All use `local-lvm` storage. Ubuntu/Arch: 4GB RAM, 4 cores (1 socket), 25G disk. Omarchy: 8GB RAM, 4 cores (1 socket), 40G disk (desktop environment).

**create role** — downloads ISO (OS-specific subtasks: `arch-download.yaml`, `ubuntu-download.yaml`, `omarchy-download.yaml`), then `proxmox-create-vm.yaml` runs `qm` shell commands to build the VM.

- `arch-download.yaml` — scrapes the Arch mirror directory listing for the latest ISO filename
- `ubuntu-download.yaml` — runs `files/ubuntu-download.sh` on the remote host to find the latest LTS ISO URL
- `omarchy-download.yaml` — runs `files/omarchy-download.sh` on the remote host to find the ISO URL from omarchy.org

**post-install role** — stops the VM, removes CDROM, sets boot disk to `scsi0`, converts to template, clones the template to a new VM.

**bootstrap role** (Ubuntu) — runs *inside* the guest as root through `qm guest exec` (needs `qemu-guest-agent` + `openssh-server`, installed by hand in the VM console). Sets `/etc/sudoers.d/90-<user>` (NOPASSWD), adds the "Homelab SSH" public key (read from the 1Password SSH agent by the Justfile, passed via `BOOTSTRAP_SSH_PUBKEY`) to `authorized_keys`, then detects the VM IP and tests `ssh` + `sudo`. `just post-install ubuntu` prints the manual step, waits for a blocking `gum confirm`, then runs `bootstrap`.

**start/shutdown/destroy** — `qm start` wrapper; `shutdown` and `destroy` stop the VM gracefully (`qm shutdown --timeout 120 --forceStop 1`, force stop only as fallback).

## Callback Plugin

The `callback_plugins/beautiful_output.py` plugin produces clean, readable Ansible output. It requires `watchdog` (`pip install watchdog`).

Toggle with `just plugin on|off`. The pre-commit hook always ensures it's on before committing.

## Proxmox Target

`hosts.yaml` points to `192.168.1.115` as `root`. The `iso_directory` host var is `/var/lib/vz/template/iso`.
