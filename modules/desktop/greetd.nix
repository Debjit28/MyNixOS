# Login screen: greetd, regreet styling and its wallpaper.
{ ... }: {
  flake.nixosModules.greetd = { pkgs, ... }: {
    services.greetd = {
      enable = true;
      settings.default_session = {
        command = "${pkgs.cage}/bin/cage -s -- ${pkgs.regreet}/bin/regreet";
        user = "greeter";
      };
    };

    programs.regreet = {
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
      extraCss = ''
        window {
          background-image: url("file:///etc/greetd/wallpaper.jpg");
          background-size: cover;
          background-position: center;
        }
        box#main_box {
          background-color: rgba(0, 0, 0, 0.5);
          border-radius: 16px;
          padding: 32px;
          border: 1px solid rgba(255, 255, 255, 0.1);
        }
        entry {
          background-color: rgba(255, 255, 255, 0.1);
          border-radius: 8px;
          border: 1px solid rgba(255, 255, 255, 0.2);
          color: white;
          padding: 8px;
        }
        button {
          background-color: rgba(100, 150, 255, 0.7);
          border-radius: 8px;
          color: white;
          border: none;
          padding: 8px 16px;
        }
        button:hover {
          background-color: rgba(100, 150, 255, 0.9);
        }
        label {
          color: white;
        }
      '';
    };

    environment.etc."greetd/wallpaper.jpg".source = ../../assets/wallpapers/wallpaper.jpg;
  };
}
