# Reusable system services: audio, containers, databases, web and desktop helpers.
{ ... }: {
  flake.nixosModules.services = { pkgs, ... }: {
    # Audio
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    virtualisation.docker.enable = true;

    services.mongodb = {
      enable = true;
      package = pkgs.mongodb-ce;
    };

    services.postgresql = {
      enable = true;
      package = pkgs.postgresql_16;
      dataDir = "/var/lib/postgresql/16";
      enableTCPIP = true;
      authentication = pkgs.lib.mkOverride 10 ''
        local all all trust
        host  all all 127.0.0.1/32 trust
        host  all all 172.17.0.0/16 md5 '';
    };

    services.redis.servers."" = {
      enable = true;
      port = 6379;
    };
    services.nginx = {
      enable = true;
      virtualHosts."localhost" = {
        locations."/" = {
          proxyPass = "http://127.0.0.1:8000";
          proxyWebsockets = true;
        };
      };
    };

    services.flatpak.enable = true;
    services.printing.enable = true;
    services.udev.packages = with pkgs; [
      rpi-imager
    ];
    services.gvfs.enable = true;
    services.tumbler.enable = true; # thumbnails for thunar
  };
}
