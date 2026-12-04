# Reusable networking: NetworkManager, firewall, SSH and mDNS.
{ ... }: {
  flake.nixosModules.networking = {
    networking.networkmanager.enable = true;
    networking.firewall.allowedTCPPorts = [ 22 80 ];

    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
      };
    };
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
  };
}
