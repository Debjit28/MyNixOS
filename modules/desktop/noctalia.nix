{ inputs, ... }: {
  perSystem = { pkgs, ... }: {
    packages.myNoctalia = inputs.wrapper-modules.wrappers.noctalia-shell.wrap {
      inherit pkgs;

      # Raw Noctalia settings live in config/noctalia/config.json.
      settings = (builtins.fromJSON (builtins.readFile ../../config/noctalia/config.json)).settings;
    };
  };
}
