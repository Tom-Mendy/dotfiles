{
  flake.nixosModules.user =
    { config, lib, ... }:
    {
      options.dotfiles.username = lib.mkOption {
        type = lib.types.str;
        default = "tmendy";
        description = "Primary user account name for this host.";
      };

      config = {
        users.users.${config.dotfiles.username} = {
          isNormalUser = true;
          description = "Tom Mendy";
          extraGroups = [
            "networkmanager"
            "render"
            "video"
            "wheel"
          ];
        };
      };
    };
}
