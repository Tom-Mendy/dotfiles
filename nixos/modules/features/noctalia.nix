{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      syncGtkTheme = pkgs.writeShellApplication {
        name = "noctalia-sync-gtk-theme";
        runtimeInputs = [
          pkgs.dconf
          pkgs.xfconf
        ];
        text = ''
          mode="''${NOCTALIA_THEME_MODE:-$(${lib.getExe pkgs.noctalia} msg theme-mode-get)}"
          case "$mode" in
            dark) theme=adw-gtk3-dark; preference=prefer-dark; darkMode=true ;;
            light) theme=adw-gtk3; preference=prefer-light; darkMode=false ;;
            *) echo "Invalid theme mode: $mode" >&2; exit 1 ;;
          esac

          dconf write /org/gnome/desktop/interface/gtk-theme "'$theme'"
          dconf write /org/gnome/desktop/interface/color-scheme "'$preference'"
          xfconf-query -c xsettings -p /Net/ThemeName -n -t string -s "$theme"

          for version in 3.0 4.0; do
            directory="''${XDG_CONFIG_HOME:-$HOME/.config}/gtk-$version"
            mkdir -p "$directory"
            ${lib.getExe pkgs.crudini} --set "$directory/settings.ini" Settings gtk-theme "$theme"
            ${lib.getExe pkgs.crudini} --set "$directory/settings.ini" Settings gtk-application-prefer-dark-theme "$darkMode"
          done
        '';
      };
    in
    {
      packages.myNoctalia = inputs.wrapper-modules.wrappers.noctalia.wrap (
        { ... }:
        {
          inherit pkgs;
          env.TERMINAL = lib.getExe pkgs.ghostty;
          settings = {
            theme = {
              source = "builtin";
              builtin = "Noctalia";
              mode = "auto";
              pure_black_dark = true;
              templates = {
                enable_builtin_templates = true;
                builtin_ids = [ "luciole" ];
              };
            };

            hooks = {
              started = lib.getExe syncGtkTheme;
              theme_mode_changed = lib.getExe syncGtkTheme;
            };

            bar.default = {
              position = "top";
              thickness = 28;
              margin_ends = 0;
              radius = 0;
              start = [
                "launcher"
                "clock"
                "active_window"
              ];
              center = [ "workspaces" ];
              end = [
                "tray"
                "notifications"
                "battery"
                "volume"
                "brightness"
                "control-center"
              ];
              # monitor."eDP-1".auto_hide = true;
            };

            shell = {
              clipboard_enabled = true;
              clipboard_auto_paste = "auto";
              polkit_agent = true;
              launch_apps_as_systemd_services = false;
              launch_apps_custom_command = "${lib.getExe pkgs.app2unit} -- $CMD";
              launcher.app_grid = true;
              panel.launcher_position = "top_center";
            };

            location.auto_locate = true;

            dock.enabled = false;
            idle.behavior.screen-off = {
              enabled = true;
              action = "screen_off";
              timeout = 300;
            };
            nightlight.enabled = true;
            osd = {
              enabled = true;
              position = "top_center";
              background_opacity = 0.5;
              hide_delay_ms = 1000;
              kinds.media = false;
            };
            wallpaper = {
              enabled = true;
              directory = "~/Pictures/Wallpapers";
            };
          };
        }
      );
    };
}
