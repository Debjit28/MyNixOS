# Desktop fonts and system keyboard layout.
{ ... }: {
  flake.nixosModules.fonts = { pkgs, ... }: {
    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };

    fonts = {
      enableDefaultPackages = true;
      packages = with pkgs; [
        nerd-fonts.jetbrains-mono
      ];
    };
  };
}
