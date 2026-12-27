{
  flake.nixosModules.git =
    { config, ... }:
    {
      programs.git = {
        enable = true;
        lfs.enable = true;
        config = {
          user.name = "Tom Mendy";
          user.email = "tom.mendy@epitech.eu";
          safe.directory = "/home/${config.dotfiles.username}/dotfiles";
        };
      };
    };
}
