{ config, inputs, ... }:

let
  dotfiles = "${config.home.homeDirectory}/nixos-dotfiles/config";
  link = path: config.lib.file.mkOutOfStoreSymlink path;
in
{
  home.username = "alex";
  home.homeDirectory = "/home/alex";

  # This host is accessed through SSH and needs no user font configuration.
  fonts.fontconfig.enable = false;

  imports = [
    inputs.rex.homeManagerModules.default
    ../common.nix
    ../packages.nix
    ../dotfiles.nix
  ];
  # profile specific
  home.file.".ssh/config".source = link "${dotfiles}/ssh/nixos-mini/config";

  programs.rex = {
    enable = true;
    # SSH configuration is managed separately; the host supplies the guard.
    sshGuard = false;
  };
}
