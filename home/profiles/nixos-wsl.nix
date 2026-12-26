{ inputs, pkgsUnstable, ... }:

{
  home.username = "alex";
  home.homeDirectory = "/home/alex";

  # Match the pinned nixpkgs-unstable/Home Manager release. This is a new
  # target, so there is no older state to preserve.
  home.stateVersion = "27.05";

  imports = [
    inputs.rex.homeManagerModules.default
    ../packages.nix
    ../programs/fish.nix
  ];

  # Lean shared packages plus the WSL-specific CLI. Helix and the laptop
  # profiles are intentionally not imported here.
  home.packages = [
    pkgsUnstable.opencode
  ];

  # Linger starts the user manager before login. OpenCode owns the background
  # server and reconnects OpenTunnel when enabled in its per-user settings.
  systemd.user.services.opencode = {
    Unit.Description = "OpenCode background service";

    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgsUnstable.opencode}/bin/opencode service start";
      ExecStop = "${pkgsUnstable.opencode}/bin/opencode service stop";
      Restart = "on-failure";
      RestartSec = 10;
    };

    Install.WantedBy = [ "default.target" ];
  };

  programs.ssh = {
    enable = true;
    # Do not depend on Home Manager's default Host * values.
    enableDefaultConfig = false;
    settings = {
      "github.com" = {
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519_mindnbytes";
        IdentitiesOnly = "yes";
      };
      "github-ad.com" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = "yes";
      };
    };
  };

  # On-demand personal Rex server: the first rex command starts it, and no
  # long-running services.rex unit is enabled. NixOS sets linger for alex so
  # SSH/Rex sessions survive disconnects.
  programs.rex = {
    enable = true;

    # The official Home Manager module adds the SSH compatibility guard to
    # the managed ~/.ssh/config without a duplicate host-level Include.
    sshGuard = true;
  };
}
