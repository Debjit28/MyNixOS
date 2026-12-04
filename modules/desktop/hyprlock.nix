# Lock screen for the logged-in Niri session. Login stays with greetd + ReGreet.
{ ... }: {
  flake.nixosModules.hyprlock = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      hyprlock
      swayidle
    ];

    # Hyprlock authenticates through its own PAM service; greetd is untouched.
    security.pam.services.hyprlock = { };

    # Hyprlock finds its config via the XDG search path (no Home Manager).
    # The background uses a screenshot of the live desktop, so it always shows
    # whatever wallpaper Noctalia is currently displaying.
    environment.etc."xdg/hypr/hyprlock.conf".source = ../../config/hypr/hyprlock.conf;
  };
}
