# Machine composition: reusable modules plus values unique to this host.
{ self, ... }: {
  flake.nixosModules.myMachineConfiguration = {
    imports = [
      self.nixosModules.myMachineHardware
      self.nixosModules.system
      self.nixosModules.networking
      self.nixosModules.users
      self.nixosModules.services
      self.nixosModules.greetd
      self.nixosModules.hyprlock
      self.nixosModules.fonts
      self.nixosModules.apps
      self.nixosModules.shell
      self.nixosModules.bluetooth
      self.nixosModules.niri
    ];

    networking.hostName = "MrFool";
  };
}
