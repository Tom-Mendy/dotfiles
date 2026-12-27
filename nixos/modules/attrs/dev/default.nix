{ self, ... }:
{
  flake.nixosModules.dev = {
    imports = with self.nixosModules; [
      containers
      devCore
      devExtra
    ];
  };
}
