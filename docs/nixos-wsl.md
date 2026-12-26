# NixOS on WSL

`nixosConfigurations.nixos-wsl` is an x86_64 NixOS-WSL target for the confirmed
x86-64 Windows machine. It is separate from the mini and the MacBook, so neither
existing host changes. The target configures SSH and Tailscale inside WSL; it
does not manage Windows Tailscale or Windows SSH.

The target has been built and deployed. After a Windows reboot without an
interactive Windows login, the scheduled startup task started WSL and its
Tailscale and SSH services; the Mac connected successfully over the tailnet.

## Pinned inputs

- `nixos-wsl` from `main`.
- `nixpkgs-unstable` from the existing input.
- `home-manager-unstable` from `master`, following `nixpkgs-unstable`.

All three are pinned in `flake.lock`; update them deliberately. The new target
uses `system.stateVersion = "27.05"` and `home.stateVersion = "27.05"` to match
the unstable release line reported by the pinned inputs. There is no older WSL
state to preserve.

## What the target configures

- NixOS-WSL with `alex` as the WSL default user, Fish as the shell, and linger
  enabled so user services and sessions survive SSH disconnects while the WSL
  distribution is running.
- Shared Home Manager packages from `home/packages.nix`, Fish, and OpenCode.
  Helix, the MacBook packages, and the dotfile symlinks are intentionally not
  imported.
- The official Rex Home Manager module. The personal server is on demand: the
  first `rex` command starts it, and no `services.rex` systemd unit is enabled.
- The Rex SSH compatibility guard and GitHub identity selection through Home
  Manager's managed `~/.ssh/config`. Private keys are stored outside Git.
- Tailscale as a NixOS service inside WSL. Enrollment is manual; no auth key is
  committed, and no Windows Tailscale client is configured.
- OpenSSH inside WSL with password and keyboard-interactive authentication
  disabled, root login disabled, and only `alex` allowed.
- NixOS's default `users.mutableUsers = true` is left unchanged. The target does
  not declaratively delete the stock `nixos` account or its home.

## SSH key

The target reuses the existing public key already authorized for the Mac on
`nixos-btw`:

```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAEBc+D/LqeB3835KXSM5J/dSU1nPwiszC5pPcGpykoi macbook-to-nixos-mini
```

This is a public key, not a secret. It is reused only because it is the Mac's
existing key for Linux hosts. No new key, password, token, or Tailscale auth
key is invented or stored here. If the Mac should use a different key for WSL,
replace this entry deliberately.

## Sudo and account model

NixOS-WSL sets `security.sudo.wheelNeedsPassword = false` by default, and
`wsl.defaultUser` puts `alex` in `wheel`. With no password set, sudo inside the
distribution is passwordless. This is a local privilege risk for anyone who can
launch or reach the WSL distribution. This repository leaves the NixOS-WSL
default unchanged and does not invent a password. If password-protected sudo is
wanted, set a password and deliberately set
`security.sudo.wheelNeedsPassword = true` in a separate change.

`users.mutableUsers` also remains at the NixOS default (`true`). The stock
NixOS-WSL installation starts with a `nixos` account at UID 1000. Applying this
target may create `alex` with the same UID 1000. NixOS user activation may
remove the old `nixos` account because it was declaratively managed and is no
longer declared, but do not assume that happened. Check the account and UID
state after the user change before cleaning anything up.

## Bootstrap: changing the default user

Stock NixOS-WSL starts with the `nixos` user. This target sets
`wsl.defaultUser = "alex"`, so the first apply is a default-user change.
Upstream NixOS-WSL's `change-username` guide and its `username-change` test
require `nixos-rebuild boot`, followed by a terminate/activation/terminate
cycle. **Do not use `nixos-rebuild switch` for this account change.**

The sequence below follows that upstream process, specifically the pinned
NixOS-WSL `docs/src/how-to/change-username.md` and
`tests/username-change/username-change.Tests.ps1`. This sequence was used for
the initial deployment. `NixOS` is the upstream default distribution name;
substitute the name used during installation.

1. Install NixOS-WSL using its upstream instructions on the x86-64 WSL2 Windows
   system. The former Ubuntu distribution was removed separately with approval.
2. Put this checkout somewhere readable by the stock user, for example
   `/home/nixos/nixos-dotfiles`. `/home/alex` does not exist until the user
   change is activated.
3. Build the new generation without switching to it:

   ```sh
   cd /home/nixos/nixos-dotfiles
   sudo nixos-rebuild boot --flake .#nixos-wsl
   ```

   Stock NixOS-WSL may not have flake support enabled in the current system.
   If `--flake` is rejected because experimental features are disabled, enable
   `nix-command` and `flakes` in the current configuration first. The target
   enables them for future rebuilds.

4. From Windows PowerShell or Command Prompt, terminate only the NixOS
   distribution:

   ```powershell
   wsl -t NixOS
   ```

   Do not use `wsl --shutdown` here. That stops every WSL distribution and is
   broader than this account change needs.

5. Start the distribution once as root so the pending activation runs, then
   exit immediately:

   ```powershell
   wsl -d NixOS --user root exit
   ```

6. Terminate the NixOS distribution again:

   ```powershell
   wsl -t NixOS
   ```

7. Open a normal WSL shell:

   ```powershell
   wsl -d NixOS
   ```

8. Verify the new account before doing anything else:

   ```sh
   whoami
   id alex
   getent passwd alex
   getent passwd | awk -F: '$3 == 1000 { print $1, $3 }'
   ```

   `whoami` should report `alex`. If the UID lookup shows more than one account
   at UID 1000, stop and resolve that explicitly instead of deleting an
   account.

After the account change is verified, the checkout can be moved or cloned to
`/home/alex/nixos-dotfiles` to match the other machines. Later changes that do
not alter `wsl.defaultUser` can use `switch`.

## Old `nixos` account

Do not delete the stock `nixos` account until `alex` is confirmed working. In
particular, verify that `alex` can start a normal WSL shell, use `sudo`, and
(once networking is tested) use the intended SSH, Tailscale, and Rex paths.

If `getent passwd nixos` still returns an account after that verification,
inspect the state before cleanup:

```sh
getent passwd nixos
getent passwd | awk -F: '$3 == 1000 { print $1, $3 }'
sudo ls -la /home/nixos
```

If `nixos` and `alex` both have UID 1000, do not delete or recursively `chown`
anything. Numeric UID 1000 owns both accounts' files until this is resolved,
so files under `/home/nixos` can appear to belong to `alex`. Stop and resolve
the UID/account state deliberately.

With a verified `alex` account and no duplicated UID, an explicit manual cleanup
can be considered:

```sh
sudo userdel nixos
```

`userdel` removes the account but leaves `/home/nixos`. The bootstrap checkout
may still live there, so move it to `/home/alex/nixos-dotfiles` first if that is
the desired layout. Inspect the remaining directory and remove it only if its
contents are understood and no longer needed. Do not use `userdel -r` or
recursive deletion as an automatic step. This repository does not delete the
account or home for you, and does not add an activation script that does so.

## Linger, WSL shutdown, and tailnet reachability

Linger keeps systemd's user manager, and a running on-demand Rex server and its
sessions, alive while the WSL distribution is running. It does not survive
`wsl -t NixOS`, `wsl --shutdown`, a Windows restart, or a WSL distribution
restart. Tailscale and the SSH server are also inside WSL and stop with the
distribution.

Starting WSL is therefore required for SSH, Tailscale, and Rex availability.
Linger cannot keep them running while the distribution is stopped. The desired
unattended Windows startup mechanism still needs implementation and testing.

The Mac reaches WSL directly over its Tailscale node:

```sh
ssh alex@nixos-wsl.taila99cee.ts.net
rex -S ssh://alex@nixos-wsl.taila99cee.ts.net ls
```

In Rex for Mac, add `ssh://alex@nixos-wsl.taila99cee.ts.net` as a remote host.
Check `tailscale status` inside WSL if connectivity fails.

SSH listens on all WSL interfaces, not just Tailscale. The pinned NixOS-WSL
module masks `firewall.service`; Windows can reach the WSL private address on
port 22. A direct connection from the Mac to that private address timed out,
but that single test does not establish a general network isolation guarantee.
SSH requires an authorized key. Review Windows/Hyper-V firewall policy and
restrict SSH further if tailnet-only access is required.

## Startup

Windows Task Scheduler manages `Start NixOS WSL` outside NixOS. It runs under
the Windows account that owns the distribution, whether or not that account is
logged in, with an at-startup trigger and no execution time limit. Its action:

```text
C:\Windows\System32\wsl.exe -d NixOS --exec /run/current-system/sw/bin/sleep infinity
```

The sleep process keeps WSL alive; systemd starts Tailscale and SSH. This was
verified after a Windows reboot before interactive login. The task currently
does not start or continue on battery power.

Home Manager starts the shared OpenCode server through `opencode.service` in
alex's systemd user manager. Linger starts the manager without a login.
OpenCode reconnects OpenTunnel when remote access is enabled in its per-user
settings. Pairing credentials and tunnel configuration stay outside Nix.

```sh
systemctl --user status opencode
opencode service status
journalctl --user -u opencode -b
```

The oneshot unit retries failed starts. `active (exited)` means the start
command succeeded; systemd does not monitor the background server afterward.
Check the server with `opencode service status` before opening a client, which
can start it on demand. To recover a stopped server, run
`systemctl --user restart opencode` once any active work has finished.

## Verification

Evaluation only, without building:

```sh
nix eval --raw 'path:.#nixosConfigurations.nixos-wsl.config.system.build.toplevel.drvPath'
nix eval --raw 'path:.#nixosConfigurations.nixos-wsl.config.home-manager.users.alex.home.activationPackage.drvPath'
```

Use `.#` instead of `path:.#` once the new files are committed. The initial
build, account-change bootstrap, Tailscale enrollment, Mac SSH access, and
Windows startup have been tested.
