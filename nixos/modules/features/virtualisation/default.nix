{
  flake.nixosModules.virtualisation =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      virtualisation.libvirtd = {
        enable = true;
        qemu = {
          package = pkgs.qemu_kvm;
          runAsRoot = true;
          swtpm.enable = true;
        };
      };

      programs.virt-manager.enable = true;
      users.users.${config.dotfiles.username}.extraGroups = lib.mkAfter [
        "input"
        "libvirtd"
      ];

      environment.systemPackages = with pkgs; [
        qemu
        virtio-win
      ];
    };
}
