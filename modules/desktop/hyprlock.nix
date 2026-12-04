# Lock screen for the logged-in Niri session. Login stays with greetd + ReGreet.
{ ... }: {
  flake.nixosModules.hyprlock = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      hyprlock
      swayidle
    ];

    # Hyprlock authenticates through its own PAM service; greetd is untouched.
    security.pam.services.hyprlock = { };

    # Hyprlock finds these via its XDG config search path (no Home Manager).
    environment.etc."xdg/hypr/hyprlock.conf".source = ../../config/hypr/hyprlock.conf;
    environment.etc."xdg/hypr/wallpaper.jpg".source = ../../assets/wallpapers/wallpaper.jpg;
  };
}
