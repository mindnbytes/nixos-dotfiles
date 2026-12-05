{ pkgs, ... }:

{
  wsl = {
    enable = true;
    # NixOS-WSL creates this user and writes it to /etc/wsl.conf. The same
    # account is used for Home Manager; no separate host user is added.
    defaultUser = "alex";
  };

  networking.hostName = "nixos-wsl";

  time.timeZone = "Europe/Berlin";

  # NixOS-WSL creates alex (uid 1000, wheel) from wsl.defaultUser. Add only
  # the host-specific settings here so the user is not defined twice.
  # users.mutableUsers stays at the NixOS default (true); the stock nixos
  # account is not deleted declaratively. Verify alex before any manual cleanup.
  users.users.alex = {
    linger = true;
    shell = pkgs.fish;

    # Existing public key already authorized for the Mac on nixos-btw.
    # Reuse it instead of creating another credential; see docs/nixos-wsl.md.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAEBc+D/LqeB3835KXSM5J/dSU1nPwiszC5pPcGpykoi macbook-to-nixos-mini"
    ];
  };

  programs.fish.enable = true;

  # SSH is served inside WSL. Windows port forwarding and Windows firewall
  # rules are intentionally not configured here.
  services.openssh = {
    enable = true;
    openFirewall = true;

    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";

      AllowUsers = [ "alex" ];
    };
  };

  # Tailscale runs inside WSL; no Windows Tailscale client is part of this
  # target.
  services.tailscale.enable = true;

  environment.systemPackages = with pkgs; [
    git
    wget
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # New target on the pinned nixpkgs-unstable release (currently 27.05).
  system.stateVersion = "27.05";
}
