{
  flake.nixosModules.theming =
    { lib, pkgs, ... }:
    let
      # The upstream Display launcher is restricted to XFCE.
      xfceDisplayLauncher = pkgs.runCommand "xfce-display-launcher" { } ''
        mkdir -p "$out/share/applications"
        sed '/^OnlyShowIn=/d' \
          ${pkgs.xfce4-settings}/share/applications/xfce-display-settings.desktop \
          > "$out/share/applications/xfce-display-settings.desktop"
      '';
    in
    {
      environment.systemPackages = [
        pkgs.adw-gtk3
        pkgs.adwaita-icon-theme
        pkgs.bibata-cursors
        pkgs.gsettings-desktop-schemas
        pkgs.kdePackages.breeze-icons
        pkgs.xfce4-settings
        (lib.hiPrio xfceDisplayLauncher)
      ];

      programs.xfconf.enable = true;
      programs.dconf.enable = true;

      # Valeurs initiales ; le hook Noctalia bascule ensuite le thème GTK3
      # et la préférence clair/sombre ensemble.
      programs.dconf.profiles.user.databases = [
        {
          settings = {
            "org/gnome/desktop/interface" = {
              gtk-theme = "adw-gtk3";
              icon-theme = "Adwaita";
              cursor-theme = "Bibata-Modern-Amber";
              color-scheme = "prefer-light";
            };
          };
        }
      ];

      systemd.user.services.xfsettingsd = {
        description = "XFCE settings daemon";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.xfce4-settings}/bin/xfsettingsd --replace";
          Restart = "on-failure";
        };
      };
    };
}
