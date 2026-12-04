# The personal user account shared across machines.
{ ... }: {
  flake.nixosModules.users = { pkgs, ... }: {
    users.users.mr_fool = {
      isNormalUser = true;
      description = "Mr Fool";
      extraGroups = [ "networkmanager" "wheel" "wireshark" "docker" "video" "audio" ];
      shell = pkgs.zsh;
    };
  };
}
