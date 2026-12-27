{ self, ... }:
{
  flake.nixosModules.networking = {
    imports = with self.nixosModules; [
      ssh
      tailscale
    ];

    networking.networkmanager.enable = true;
  };
}
