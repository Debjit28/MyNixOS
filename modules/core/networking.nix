# Reusable networking: NetworkManager, firewall, SSH, mDNS and Wi-Fi hotspot.
{ ... }: {
  flake.nixosModules.networking = { pkgs, ... }: let
    # SSID is public; the password lives in ~/.config/hotspot/password only.
    hotspotSSID = "MrFool Hotspot";
    apProfile = "hotspot-ap"; # concurrent virtual AP (upstream = Wi-Fi)
    phyProfile = "hotspot"; # physical AP fallback (Ethernet/USB upstream)

    findSta = ''
      # Prefer the Wi-Fi device with a real upstream connection over an AP vif.
      sta=$(nmcli -t -f DEVICE,TYPE,CONNECTION device status | awk -F: '$2 == "wifi" && $1 !~ /^p2p-dev-/ && $3 != "--" && $3 != "hotspot" && $3 != "hotspot-ap" { print $1; exit }')
      if [ -z "$sta" ]; then
        sta=$(nmcli -t -f DEVICE,TYPE device status | awk -F: '$2 == "wifi" && $1 !~ /^p2p-dev-/ { print $1; exit }')
      fi
      [ -n "$sta" ] || { echo "No Wi-Fi device found" >&2; exit 1; }
    '';

    # The only privileged operations: create/delete the single virtual AP vif.
    # No arguments are accepted beyond add|del; names and PHY are derived, never supplied.
    vifHelper = pkgs.writeShellScriptBin "hotspot-vif" ''
      set -eu

      ${findSta}
      phy=$(cat /sys/class/net/"$sta"/phy80211/name)
      ap_name=hotspot-ap

      resolve_vif() {
        for d in /sys/class/net/*; do
          n=''${d##*/}
          [ "$n" = "$sta" ] && continue
          case "$n" in p2p-dev-*) continue ;; esac
          [ -e "$d/phy80211" ] || continue
          [ "$(cat "$d/phy80211/name")" = "$phy" ] || continue
          printf '%s\n' "$n"
          return 0
        done
        return 1
      }

      case "''${1:-}" in
        add)
          if ! ip link show "$ap_name" >/dev/null 2>&1; then
            mac=$(cat /sys/class/net/"$sta"/address)
            apmac="02:''${mac#*:}"
            iw phy "$phy" interface add "$ap_name" type __ap addr "$apmac"
          fi
          apif=$(resolve_vif) || { echo "Virtual AP interface was not created" >&2; exit 1; }
          mode=$(iw dev "$apif" info | awk '/type/ { print $2; exit }')
          if [ "$mode" != "AP" ] && [ "$mode" != "__ap" ]; then
            iw dev "$apif" set type __ap 2>/dev/null || true
            mode=$(iw dev "$apif" info | awk '/type/ { print $2; exit }')
          fi
          case "$mode" in
            AP|__ap) printf '%s\n' "$apif" ;;
            *) echo "Virtual interface $apif is type $mode, not AP" >&2; exit 1 ;;
          esac
          ;;
        del)
          if apif=$(resolve_vif); then
            [ "$apif" != "$sta" ] && iw dev "$apif" del
          fi
          ;;
        *)
          echo "usage: hotspot-vif add|del" >&2
          exit 2
          ;;
      esac
    '';

    vifCmd = "${vifHelper}/bin/hotspot-vif";

    hotspotStart = pkgs.writeShellScriptBin "hotspot-start" ''
      set -eu

      secret_file="''${XDG_CONFIG_HOME:-''${HOME}/.config}/hotspot/password"
      if [ ! -r "$secret_file" ]; then
        echo "No hotspot password at $secret_file" >&2
        echo "Create it with: mkdir -p ''${XDG_CONFIG_HOME:-''${HOME}/.config}/hotspot && umask 077 && printf '%s' 'YOUR_PASSWORD' > $secret_file" >&2
        exit 1
      fi

      ${findSta}

      upstream=$(nmcli -g GENERAL.CONNECTION device show "$sta")
      case "$upstream" in
        ${pkgs.lib.escapeShellArg phyProfile}|${pkgs.lib.escapeShellArg apProfile}) upstream="" ;;
      esac

      profile=${pkgs.lib.escapeShellArg phyProfile}
      if [ -n "$upstream" ] && [ "$upstream" != "--" ]; then
        # Upstream is Wi-Fi: use the privileged helper for the virtual AP only.
        info=$(iw dev "$sta" info)
        channel=$(printf '%s\n' "$info" | awk '/channel/ { print $2; exit }')
        width=$(printf '%s\n' "$info" | sed -n 's/.*width: \([0-9]*\).*/\1/p')
        [ -n "$channel" ] || { echo "Upstream Wi-Fi is not associated; cannot set AP channel" >&2; exit 1; }
        if [ "$channel" -le 14 ]; then band=bg; else band=a; fi

        mac=$(cat /sys/class/net/"$sta"/address)
        apmac="02:''${mac#*:}"

        if ! apif=$(sudo -n ${pkgs.lib.escapeShellArg vifCmd} add); then
          echo "Could not create the virtual AP interface; upstream Wi-Fi was left untouched" >&2
          exit 1
        fi
        [ -n "$apif" ] || { echo "Helper returned no interface name" >&2; exit 1; }
        [ -d "/sys/class/net/$apif" ] || { echo "Virtual AP interface $apif is missing" >&2; exit 1; }
        [ "$apif" != "$sta" ] || { echo "Refusing to use the upstream interface as AP" >&2; exit 1; }

        if ! nmcli -t -f NAME connection show | grep -qx ${pkgs.lib.escapeShellArg apProfile}; then
          nmcli connection add type wifi con-name ${pkgs.lib.escapeShellArg apProfile} ifname "$apif" \
            802-11-wireless.mode ap \
            802-11-wireless.ssid ${pkgs.lib.escapeShellArg hotspotSSID} \
            802-11-wireless-security.key-mgmt wpa-psk \
            ipv4.method shared ipv6.method ignore \
            connection.autoconnect no
        fi
        nmcli device set "$apif" autoconnect no 2>/dev/null || true
        nmcli connection modify ${pkgs.lib.escapeShellArg apProfile} \
          connection.interface-name "$apif" \
          802-11-wireless.band "$band" \
          802-11-wireless.channel "$channel" \
          802-11-wireless.cloned-mac-address "$apmac"
        nmcli connection modify ${pkgs.lib.escapeShellArg apProfile} \
          802-11-wireless.channel-width "''${width:-20}" 2>/dev/null || true
        profile=${pkgs.lib.escapeShellArg apProfile}

        cleanup() {
          nmcli connection down id ${pkgs.lib.escapeShellArg apProfile} 2>/dev/null || true
          sudo -n ${pkgs.lib.escapeShellArg vifCmd} del 2>/dev/null || true
        }
      else
        # No upstream Wi-Fi: the physical AP is safe (Ethernet/USB tethering upstream).
        if ! nmcli -t -f NAME connection show | grep -qx ${pkgs.lib.escapeShellArg phyProfile}; then
          nmcli connection add type wifi con-name ${pkgs.lib.escapeShellArg phyProfile} ifname "$sta" \
            802-11-wireless.mode ap \
            802-11-wireless.ssid ${pkgs.lib.escapeShellArg hotspotSSID} \
            802-11-wireless-security.key-mgmt wpa-psk \
            ipv4.method shared ipv6.method ignore \
            connection.autoconnect no
        fi
        cleanup() { :; }
      fi

      # Pass the PSK via a temporary file so it never appears in process arguments.
      tmp=$(mktemp)
      trap 'rm -f "$tmp"' EXIT
      umask 077
      printf '802-11-wireless-security.psk:%s\n' "$(cat "$secret_file")" > "$tmp"
      if ! nmcli connection up id "$profile" passwd-file "$tmp"; then
        cleanup
        echo "Hotspot activation failed; upstream Wi-Fi was left untouched" >&2
        exit 1
      fi

      if [ "$profile" = ${pkgs.lib.escapeShellArg apProfile} ]; then
        # Verify all concurrent-mode invariants; roll back on any failure.
        now=$(nmcli -g GENERAL.CONNECTION device show "$sta")
        if [ "$now" != "$upstream" ]; then
          cleanup
          echo "Upstream Wi-Fi changed from $upstream to $now; rolling back" >&2
          exit 1
        fi
        apinfo=$(iw dev "$apif" info)
        apmode=$(printf '%s\n' "$apinfo" | awk '/type/ { print $2; exit }')
        apchannel=$(printf '%s\n' "$apinfo" | awk '/channel/ { print $2; exit }')
        if [ "$apmode" != "AP" ] && [ "$apmode" != "__ap" ]; then
          cleanup
          echo "Virtual interface $apif is $apmode, not AP; rolling back" >&2
          exit 1
        fi
        if [ "$apchannel" != "$channel" ]; then
          cleanup
          echo "Channel mismatch: upstream $channel, AP $apchannel; rolling back" >&2
          exit 1
        fi
        if ! nmcli -t -f NAME connection show --active | grep -qx ${pkgs.lib.escapeShellArg apProfile}; then
          cleanup
          echo "NetworkManager does not report the hotspot active; rolling back" >&2
          exit 1
        fi
        echo "Hotspot active on $apif (AP mode, channel $channel); upstream $upstream unchanged"
      else
        echo "Hotspot active on $sta (physical fallback)"
      fi
    '';

    hotspotStop = pkgs.writeShellScriptBin "hotspot-stop" ''
      set -eu

      # Only AP profiles are brought down; the upstream Wi-Fi profile is untouched.
      for profile in ${pkgs.lib.escapeShellArg apProfile} ${pkgs.lib.escapeShellArg phyProfile}; do
        if nmcli -t -f NAME connection show --active | grep -qx "$profile"; then
          nmcli connection down id "$profile"
        fi
      done

      # The helper deletes only the virtual vif, never the physical client device.
      sudo -n ${pkgs.lib.escapeShellArg vifCmd} del
      echo "Hotspot stopped; upstream Wi-Fi was left connected"
    '';

    hotspotStatus = pkgs.writeShellScriptBin "hotspot-status" ''
      set -eu

      ${findSta}
      conn=$(nmcli -g GENERAL.CONNECTION device show "$sta")
      if [ -n "$conn" ] && [ "$conn" != "--" ]; then
        ssid=$(nmcli -g 802-11-wireless.ssid connection show "$conn" 2>/dev/null || echo "$conn")
        echo "UPSTREAM: $sta is connected to $ssid (connection: $conn)"
      else
        echo "UPSTREAM: $sta is not connected to a Wi-Fi network"
      fi

      found=no
      for profile in ${pkgs.lib.escapeShellArg apProfile} ${pkgs.lib.escapeShellArg phyProfile}; do
        if nmcli -t -f NAME connection show --active | grep -qx "$profile"; then
          dev=$(nmcli -t -f NAME,DEVICE connection show --active | awk -F: -v p="$profile" '$1 == p { print $2; exit }')
          ssid=$(nmcli -g 802-11-wireless.ssid connection show "$profile")
          ip=$(nmcli -g IP4.ADDRESS device show "$dev" 2>/dev/null | head -1)
          mode=$(iw dev "$dev" info 2>/dev/null | awk '/type/ { print $2; exit }')
          echo "HOTSPOT: active (SSID: $ssid, AP interface: $dev, mode: ''${mode:-unknown}, IPv4: ''${ip:-none})"
          found=yes
        fi
      done
      [ "$found" = yes ] || echo "HOTSPOT: inactive"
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

    # NetworkManager spawns dnsmasq for "shared" connections; iw is read by users.
    environment.systemPackages = [
      pkgs.dnsmasq
      pkgs.iw
      vifHelper
      hotspotStart
      hotspotStop
      hotspotStatus
    ];

    # Only members of networkmanager may run this one helper as root, without a
    # password. The helper accepts just add|del and derives all names itself.
    security.sudo.extraRules = [
      {
        groups = [ "networkmanager" ];
        runAs = "root";
        commands = [
          {
            command = vifCmd;
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };
}
