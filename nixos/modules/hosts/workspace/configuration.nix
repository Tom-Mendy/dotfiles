{ self, ... }:
{
  flake.nixosModules.workspaceConfiguration =
    {
      lib,
      pkgs,
      ...
    }:
    {
      imports = with self.nixosModules; [
        core
        networking
        dev
        neovim
        zsh
      ];

      networking.hostName = "workspace";

      # Generic host settings: hardware filesystems and bootloader settings
      # remain deployment-specific and must be added by the target installer.
      nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

      boot.kernelPackages = pkgs.linuxPackages;
      boot.kernel.sysctl."vm.swappiness" = 10;
      zramSwap.memoryPercent = 25;

      networking.firewall = {
        enable = true;
        allowedTCPPorts = [ 22 ];
      };

      environment.systemPackages = with pkgs; [
        curl
        dig
        fastfetch
        htop
        jq
        tmux
        unzip
        wget
        zip
      ];

      system.stateVersion = "26.05";
    };
}
