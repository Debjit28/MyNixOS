# Reusable networking: NetworkManager, firewall, SSH, mDNS and Wi-Fi hotspot.
{ ... }: {
  flake.nixosModules.networking = { pkgs, ... }: let
    hotspotName = "hotspot";
    hotspotSSID = "MrFool Hotspot";

    hotspotStart = pkgs.writeShellScriptBin "hotspot-start" ''
      set -eu

      secret_file="''${XDG_CONFIG_HOME:-''${HOME}/.config}/hotspot/password"
      if [ ! -r "$secret_file" ]; then
        echo "No hotspot password at $secret_file" >&2
        echo "Create it with: mkdir -p ''${XDG_CONFIG_HOME:-''${HOME}/.config}/hotspot && umask 077 && printf '%s' 'YOUR_PASSWORD' > $secret_file" >&2
        exit 1
      fi

      # Create the shared AP profile once, then reuse it.
      if ! nmcli -t -f NAME connection show | grep -qx ${pkgs.lib.escapeShellArg hotspotName}; then
        iface=$(nmcli -t -f DEVICE,TYPE device status | awk -F: '$2 == "wifi" { print $1; exit }')
        if [ -z "$iface" ]; then
          echo "No Wi-Fi device found" >&2
          exit 1
        fi
        nmcli connection add type wifi con-name ${pkgs.lib.escapeShellArg hotspotName} \
          ifname "$iface" \
          802-11-wireless.mode ap \
          802-11-wireless.ssid ${pkgs.lib.escapeShellArg hotspotSSID} \
          802-11-wireless-security.key-mgmt wpa-psk \
          ipv4.method shared ipv6.method ignore \
          connection.autoconnect no
      fi

      # Pass the PSK via a temporary file so it never appears in process arguments.
      tmp=$(mktemp)
      trap 'rm -f "$tmp"' EXIT
      umask 077
      printf '802-11-wireless-security.psk:%s\n' "$(cat "$secret_file")" > "$tmp"
      nmcli connection up id ${pkgs.lib.escapeShellArg hotspotName} passwd-file "$tmp"
    '';

    hotspotStop = pkgs.writeShellScriptBin "hotspot-stop" ''
      set -eu
      if nmcli -t -f NAME connection show --active | grep -qx ${pkgs.lib.escapeShellArg hotspotName}; then
        nmcli connection down id ${pkgs.lib.escapeShellArg hotspotName}
      else
        echo "Hotspot is not active"
      fi
    '';

    hotspotStatus = pkgs.writeShellScriptBin "hotspot-status" ''
      set -eu
      if nmcli -t -f NAME connection show --active | grep -qx ${pkgs.lib.escapeShellArg hotspotName}; then
        echo "Hotspot active: $(nmcli -g 802-11-wireless.ssid connection show ${pkgs.lib.escapeShellArg hotspotName})"
      else
        echo "Hotspot inactive"
      fi
    '';
  in {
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

    # NetworkManager spawns dnsmasq for "shared" connections such as the hotspot.
    environment.systemPackages = [
      pkgs.dnsmasq
      hotspotStart
      hotspotStop
      hotspotStatus
    ];
  };
}
