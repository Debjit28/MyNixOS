# Login screen: greetd -> Cage -> ReGreet, with the last Noctalia wallpaper.
{ ... }: {
  flake.nixosModules.greetd = { pkgs, config, ... }: {
    services.greetd = {
      enable = true;
      settings.default_session = {
        command = "${pkgs.cage}/bin/cage -s -- ${pkgs.regreet}/bin/regreet";
        user = "greeter";
      };
    };

    services.displayManager.regreet = {
      enable = true;
      theme = {
        name = "Adwaita-dark";
        package = pkgs.gnome-themes-extra;
      };
      iconTheme = {
        name = "Papirus-Dark";
        package = pkgs.papirus-icon-theme;
      };
      font = {
        name = "JetBrainsMono Nerd Font";
        size = 16;
      };
      extraCss = ../../config/regreet/regreet.css;
    };

    # Repository fallback. The synchronized wallpaper is generated at boot.
    environment.etc."greetd/wallpaper.jpg".source = ../../assets/wallpapers/wallpaper.jpg;

    # ReGreet starts before Niri/Noctalia, so it cannot read live session state.
    # This oneshot runs before greetd, uses the last wallpaper Noctalia persisted,
    # and writes a pre-blurred/darkened image the greeter can read. No polling,
    # no greeter privileges, and no private home files exposed to the greeter.
    systemd.services."greetd-wallpaper-sync" = {
      description = "Prepare last Noctalia wallpaper for ReGreet";
      wantedBy = [ "greetd.service" ];
      before = [ "greetd.service" ];
      path = [ pkgs.jq pkgs.imagemagick pkgs.coreutils ];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        UMask = "0022";
      };
      script = ''
        set -u
        out=/etc/greetd/current-wallpaper.jpg
        fallback=/etc/greetd/wallpaper.jpg
        cache=${config.users.users.mr_fool.home}/.cache/noctalia/wallpapers.json
        settings=${config.users.users.mr_fool.home}/.config/noctalia/settings.json
        src=""

        if [ -r "$cache" ] && [ -r "$settings" ]; then
          dark=$(jq -r '.colorSchemes.darkMode // true' "$settings" | head -1)
          if [ "$dark" = "true" ]; then key=dark; else key=light; fi
          src=$(jq -r --arg k "$key" '.wallpapers | to_entries[0].value[$k] // empty' "$cache" | head -1)
          if [ -z "$src" ]; then
            src=$(jq -r '.wallpapers | to_entries[0].value | (.light // .dark) // empty' "$cache" | head -1)
          fi
        fi

        if [ -z "$src" ] || [ ! -r "$src" ]; then src="$fallback"; fi

        render() {
          magick "$1" -auto-orient -blur 0x12 -fill black -colorize 30% -quality 88 "$out"
        }

        if ! render "$src"; then
          if ! render "$fallback"; then
            cp "$fallback" "$out"
          fi
        fi
        chmod 0644 "$out"
      '';
    };
  };
}
