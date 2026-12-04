# Shell and editor configuration.
{ ... }: {
  flake.nixosModules.shell = {
    programs.zsh = {
      enable = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      ohMyZsh = {
        enable = true;
        theme = "robbyrussell";
        plugins = [ "git" "sudo" "history" ];
      };
    };

    programs.starship = {
      enable = true;
      settings.add_newline = false;
    };

    programs.neovim = {
      enable = true;
      defaultEditor = true;
      vimAlias = true;
      viAlias = true;
    };
  };
}
