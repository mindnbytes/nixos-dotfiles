# Rex and Tailscale on the mini

The mini runs Tailscale and OpenSSH. Rex connects over SSH through the tailnet
and starts a personal server as `alex` on demand. The server and its sessions
continue running after SSH disconnects because the account has linger enabled.
There is no Rex network listener or Tailscale Serve mapping.

## Connecting

1. Connect the Mac to Tailscale. The mini must also be enrolled and online.
2. Verify SSH: `ssh alex@nixos-btw.taila99cee.ts.net`. The Mac's SSH config
   selects the mini's existing key for this hostname. When connecting from a
   new device, verify the SSH host key and authorize that device's key first.
3. In Rex for Mac, choose **Add Remote Host…** and enter
   `ssh://alex@nixos-btw.taila99cee.ts.net`. Create a session and check that
   `whoami` is `alex` and `hostname` is `nixos-btw`. Disconnect and reconnect
   to check persistence.

The CLI can connect with
`rex -S ssh://alex@nixos-btw.taila99cee.ts.net ls`. CLI host aliases and the
Mac app's host list are separate.

## Operations and security

- Tailscale supplies private network access; SSH keys authenticate the user.
  Anyone authorized to SSH as `alex` can access that account's Rex sessions.
- Sessions survive client disconnections and SSH logouts, but not a mini reboot
  or termination of the personal Rex server.
- Check `tailscale status`, `loginctl show-user alex -p Linger`, and
  `rex server status` on the mini when troubleshooting.
- Rex is a preview binary pinned by `flake.lock`. Update deliberately with
  `nix flake update rex`; review and test before relying on the update.
- Existing `home.arpa` service names do not automatically work remotely. Design
  remote Immich and monitoring access separately, without exposing them publicly.
