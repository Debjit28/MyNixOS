# Host entry point: keep machine-specific modules together here.
{ self, inputs, ... }: {
  imports = [
    ./configuration.nix
    ./hardware-configuration.nix
  ];

  flake.nixosConfigurations.myMachine = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.myMachineConfiguration
    ];
  };
}
