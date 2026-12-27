{
  flake.nixosModules.zram =
    { lib, ... }:
    {
      boot.kernel.sysctl = {
        "vm.swappiness" = lib.mkDefault 0;
        "vm.page-cluster" = lib.mkDefault 0;
      };

      zramSwap = {
        enable = true;
        algorithm = "zstd";
        memoryPercent = lib.mkDefault 50;
        priority = 100;
      };
    };
}
