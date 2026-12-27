{ self, ... }:
{
  flake.nixosModules.core = {
    imports = with self.nixosModules; [
      git
      locale
      nixSettings
      user
      zram
    ];
  };
}
