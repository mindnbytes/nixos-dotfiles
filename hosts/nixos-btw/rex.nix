{ inputs, pkgs, ... }:

{
  services.tailscale.enable = true;

  # Keep Rex's fallback for SSH connections to hosts without xterm-rex.
  programs.ssh.extraConfig = ''
    Include ${inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.rex}/share/rex/ssh_config.d/50-rex.conf
  '';
}
