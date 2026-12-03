{ self, inputs, ... }:
{
  flake.nixosModules.niri =
    {
      config,
      username,
      pkgs,
      lib,
      ...
    }:
    let
      luciole = config.programs.luciole.package;
      lucioleDesktop = "dev.noctalia.luciole.desktop";
      syncLucioleTheme = pkgs.writeShellApplication {
        name = "noctalia-sync-luciole-theme";
        runtimeInputs = [ pkgs.coreutils pkgs.jq ];
        text = ''
          palette=$1
          directory="$2"
          mkdir -p "$directory"
          temporary=$(mktemp "$directory/.colors.XXXXXX")
          trap 'rm -f "$temporary"' EXIT

          {
            echo '[colors]'
            jq -er '
              def valid_color: type == "string" and test("^#[0-9a-fA-F]{6}$");
              def hex_digits: "0123456789abcdef";
              def channels:
                ascii_downcase[1:] | explode
                | map(. as $digit | hex_digits | index([$digit] | implode))
                | [.[0]*16 + .[1], .[2]*16 + .[3], .[4]*16 + .[5]];
              def hex_byte:
                (./16 | floor) as $high | (. % 16) as $low
                | hex_digits | .[$high:$high+1] + .[$low:$low+1];
              def blend($base; $tint; $weight):
                ($base | channels) as $from | ($tint | channels) as $to
                | "#" + ([range(3) as $i
                  | ($from[$i] * (1 - $weight) + $to[$i] * $weight | round | hex_byte)]
                  | join(""));
              def accent_container($accent):
                if $accent | valid_color then blend(.mSurface; $accent; 0.25) else .mSurface end;
              if [.mPrimary, .mOnPrimary, .mSurface, .mOnSurface] | all(valid_color)
              then .
              else error("Noctalia palette is missing required colors")
              end
              |
              {
                primary: .mPrimary, on_primary: .mOnPrimary,
                secondary: .mSecondary, on_secondary: .mOnSecondary,
                tertiary: .mTertiary, on_tertiary: .mOnTertiary,
                error: .mError, on_error: .mOnError,
                surface: .mSurface, on_surface: .mOnSurface,
                primary_container: accent_container(.mPrimary), on_primary_container: .mOnSurface,
                secondary_container: accent_container(.mSecondary), on_secondary_container: .mOnSurface,
                tertiary_container: accent_container(.mTertiary), on_tertiary_container: .mOnSurface,
                error_container: accent_container(.mError), on_error_container: .mOnSurface,
                surface_container_low: blend(.mSurface; .mOnSurface; 0.04),
                surface_container: blend(.mSurface; .mOnSurface; 0.08),
                surface_container_high: blend(.mSurface; .mOnSurface; 0.12),
                surface_container_highest: blend(.mSurface; .mOnSurface; 0.16),
                on_surface_variant: .mOnSurfaceVariant,
                outline_variant: .mOutline, shadow: .mShadow,
                hover: .mHover, on_hover: .mOnHover
              }
              | to_entries[]
              | select(.value | valid_color)
              | "\(.key) = \(.value | @json)"
            ' "$palette"
          } > "$temporary"
          mv -f "$temporary" "$directory/colors.toml"
        '';
      };
      lucioleXfceHelper = pkgs.writeTextDir "share/xfce4/helpers/luciole.desktop" ''
        [Desktop Entry]
        Version=1.0
        Type=X-XFCE-Helper
        Name=Luciole
        Icon=dev.noctalia.luciole
        X-XFCE-Binaries=luciole;
        X-XFCE-Category=FileManager
        X-XFCE-Commands=${lib.getExe luciole};
        X-XFCE-CommandsWithParameter=${lib.getExe luciole} "%s";
      '';
      ghosttyXfceHelper = pkgs.writeTextDir "share/xfce4/helpers/ghostty.desktop" ''
        [Desktop Entry]
        Version=1.0
        Type=X-XFCE-Helper
        Name=Ghostty
        Icon=com.mitchellh.ghostty
        X-XFCE-Binaries=ghostty;
        X-XFCE-Category=TerminalEmulator
        X-XFCE-Commands=${lib.getExe pkgs.ghostty};
        X-XFCE-CommandsWithParameter=${lib.getExe pkgs.ghostty} -e "%s";
      '';
    in
    {
      imports = [
        inputs.luciole.nixosModules.default
        inputs.noctalia-greeter.nixosModules.default
      ];

      programs.niri = {
        enable = true;
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.myNiri;
        # Luciole provides the FileManager1 service.
        useNautilus = false;
      };

      programs.luciole.enable = true;
      programs.xfconf.enable = true;

      # Luciole reloads colors.toml in Automatic mode when Noctalia changes its palette.
      systemd.user.paths.noctalia-luciole-theme = {
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        pathConfig.PathChanged = "%E/noctalia/colors.json";
      };

      systemd.user.services.noctalia-luciole-theme = {
        description = "Sync Luciole with the Noctalia palette";
        wantedBy = [ "graphical-session.target" ];
        unitConfig.ConditionPathExists = "%E/noctalia/colors.json";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = ''${lib.getExe syncLucioleTheme} "%E/noctalia/colors.json" "%E/luciole"'';
        };
      };

      environment.systemPackages = [
        pkgs.adw-gtk3
        pkgs.adwaita-icon-theme
        pkgs.bibata-cursors
        pkgs.gsettings-desktop-schemas
        pkgs.kdePackages.breeze-icons
        pkgs.loupe
        pkgs.xfce4-settings
        ghosttyXfceHelper
        lucioleXfceHelper
        pkgs.unar
        pkgs.unrar
        pkgs.p7zip
        pkgs.seahorse
        pkgs.file-roller
      ];

      services.gvfs.enable = true;
      services.udisks2.enable = true;
      # Noctalia reads battery percentage and charging state through UPower.
      services.upower.enable = true;
      services.gnome.gnome-keyring.enable = true;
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

      # Keep the login keyring unlocked when logging in through greetd.
      # NixOS 26.11 delegates greetd PAM to `login`, which pulls in Howdy and
      # skips password auth before pam_gnome_keyring can unlock the keyring.
      security.pam.services.greetd = {
        useDefaultRules = lib.mkForce true;
        allowNullPassword = true;
        startSession = true;
        enableGnomeKeyring = true;
        rules = {
          account.login.enable = false;
          auth.login.enable = false;
          password.login.enable = false;
          session.login.enable = false;
        };
      };

      environment.etc."xdg/xfce4/helpers.rc".text = ''
        [Helpers]
        TerminalEmulator=ghostty
        FileManager=luciole
      '';

      xdg.mime = {
        enable = true;
        defaultApplications = {
          "inode/directory" = lucioleDesktop;
          "x-scheme-handler/file" = lucioleDesktop;
          "image/*" = "org.gnome.Loupe.desktop";
          "application/pdf" = "org.gnome.Papers.desktop";
          "application/zip" = "org.gnome.FileRoller.desktop";
          "application/x-zip-compressed" = "org.gnome.FileRoller.desktop";
          "application/vnd.rar" = "org.gnome.FileRoller.desktop";
          "application/x-rar" = "org.gnome.FileRoller.desktop";
        };
      };

      xdg.portal = {
        config.niri = {
          "org.freedesktop.impl.portal.Settings" = "gnome";
          "org.freedesktop.impl.portal.FileChooser" = lib.mkForce [ "luciole" "gtk" ];
        };
        extraPortals = [
          luciole
          pkgs.xdg-desktop-portal-gtk
        ];
      };

      services.displayManager.noctalia-greeter = {
        enable = true;
        settings = {
          keyboard.layout = "fr";
          session.default = "niri";
          user.default = username;
          cursor = {
            size = 24;
            theme = "Bibata-Modern-Amber";
            path = pkgs.bibata-cursors;
          };
        };
      };

      security.polkit.enable = true;
      systemd.user.services.polkit-gnome-agent = {
        description = "GNOME Polkit authentication agent";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
          Restart = "on-failure";
        };
      };
    };

  perSystem =
    {
      pkgs,
      lib,
      self',
      ...
    }:
    let
      workspaceDefs = [
        {
          key = "ampersand";
          name = "1:  Terminal";
          matches = [
            { app-id = "^com\\.mitchellh\\.ghostty$"; }
          ];
        }
        {
          key = "eacute";
          name = "2:  Code";
          matches = [
            { app-id = "^(Code|code|t3code|dev\\.zed\\.Zed)$"; }
          ];
        }
        {
          key = "quotedbl";
          name = "3:  Browser";
          matches = [
            { app-id = "^(zen|helium)$"; }
          ];
        }
        {
          key = "apostrophe";
          name = "4:  Games";
          matches = [
            { app-id = "^(Steam|steam|steam_app_[0-9]+|heroic|com\\.heroicgameslauncher\\.hgl)$"; }
          ];
        }
        {
          key = "parenleft";
          name = "5:  Files";
          matches = [
            { app-id = "^dev\\.noctalia\\.luciole$"; }
          ];
        }
        {
          key = "minus";
          name = "6:  Documents";
          matches = [
            { app-id = "^(Logseq|libreoffice-.*)$"; }
          ];
        }
        {
          key = "egrave";
          name = "7:  Media";
          matches = [
            { app-id = "^(vlc|io\\.bassi\\.Amberol|supersonic)$"; }
            { title = "^(termusic|spotify_player)$"; }
          ];
        }
        {
          key = "underscore";
          name = "8:  Virtualization";
          matches = [
            { app-id = "^(\\.virt-manager-wrapped|virt-manager)$"; }
          ];
        }
        {
          key = "ccedilla";
          name = "9:  Chat";
          matches = [
            {
              app-id = "^(Vesktop|vesktop|teams-for-linux|signal|Element|element|karere|io\\.github\\.tobagin\\.karere|Tuta Mail)$";
            }
          ];
        }
        {
          key = "agrave";
          name = "10:  General";
          matches = [
            { app-id = "^(Pavucontrol|pavucontrol|blueman-manager|\\.blueman-manager-wrapped)$"; }
          ];
        }
      ];
      workspaceRules = map (workspace: {
        inherit (workspace) matches;
        open-on-workspace = workspace.name;
        open-focused = true;
      }) (builtins.filter (workspace: workspace ? matches) workspaceDefs);
    in
    {
      packages.myNiri =
        let
          wrappedNiri = inputs.wrapper-modules.wrappers.niri.wrap {
            inherit pkgs;
            extraSettings = map (workspace: {
              workspace = _: { props = workspace.name; };
            }) workspaceDefs;
            settings = {
              spawn-at-startup = [
                (lib.getExe self'.packages.myNoctalia)
                [
                  (lib.getExe pkgs.rbw)
                  "unlock"
                ]
              ];

              xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

              prefer-no-csd = _: { };

              cursor.xcursor-theme = "Bibata-Modern-Amber";

              window-rules = [
                { open-maximized = true; }
                {
                  matches = [ { title = "^File Operation Progress$"; } ];
                  open-floating = true;
                }
              ]
              ++ workspaceRules
              ++ [
                {
                  matches = [ { title = "^Laptop Screen Mirror$"; } ];
                  open-on-output = "HDMI-A-1";
                  open-fullscreen = true;
                }
                {
                  matches = [ { is-floating = true; } ];
                  border.off = _: { };
                }
              ];

              input.keyboard = {
                xkb.layout = "fr";
                numlock = true;
              };
              input.touchpad.scroll-factor = _: {
                props = {
                  vertical = 1.0;
                  horizontal = 1.0;
                };
              };
              input.touchpad.tap = _: { };
              input.touchpad.natural-scroll = _: { };

              layout = {
                gaps = 5;
                focus-ring.off = _: { };
                border = {
                  width = 2;
                  active-gradient = _: {
                    props = {
                      from = "#33ccffee";
                      to = "#00ff99ee";
                      angle = 45;
                    };
                  };
                  inactive-color = "#595959aa";
                };
                preset-column-widths = [
                  { proportion = 1.0 / 3.0; }
                  { proportion = 1.0 / 2.0; }
                  { proportion = 2.0 / 3.0; }
                ];
              };
              gestures.hot-corners.off = _: { };

              hotkey-overlay.skip-at-startup = _: { };

              binds =
                let
                  noctalia = lib.getExe self'.packages.myNoctalia;
                  whisperDictation = lib.getExe self'.packages.myWhisperDictation;
                  action = _: { };
                  workspaceBinds = builtins.listToAttrs (
                    builtins.concatMap (workspace: [
                      {
                        name = "Mod+${workspace.key}";
                        value.focus-workspace = workspace.name;
                      }
                      {
                        name = "Mod+Shift+${workspace.key}";
                        value.move-column-to-workspace = workspace.name;
                      }
                    ]) workspaceDefs
                  );
                in
                {
                  "Mod+Return".spawn-sh = "${lib.getExe pkgs.ghostty} -e herdr";
                  "Mod+E".spawn = lib.getExe inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
                  "Mod+P" = _: {
                    props.repeat = false;
                    content.spawn = [
                      (lib.getExe pkgs.wl-mirror)
                      "--title"
                      "Laptop Screen Mirror"
                      "--fullscreen-output"
                      "HDMI-A-1"
                      "eDP-2"
                    ];
                  };
                  "Mod+Q".close-window = _: { };
                  "Mod+S".spawn-sh = "${noctalia} ipc call launcher toggle";
                  "Mod+V".spawn-sh = "${noctalia} ipc call launcher clipboard";
                  "Mod+Shift+E".quit = action;
                  "Mod+X".spawn-sh = "${noctalia} ipc call lockScreen lock";
                  "Mod+Escape".spawn-sh = "${noctalia} ipc call sessionMenu toggle";

                  "Mod+Left".focus-column-left = action;
                  "Mod+Down".focus-window-down = action;
                  "Mod+Up".focus-window-up = action;
                  "Mod+Right".focus-column-right = action;
                  "Mod+H".focus-column-left = action;
                  "Mod+J".focus-workspace-down = action;
                  "Mod+K".focus-workspace-up = action;
                  "Mod+L".focus-column-right = action;

                  "Mod+Shift+Left".move-column-left = action;
                  "Mod+Shift+Down".move-window-down = action;
                  "Mod+Shift+Up".move-window-up = action;
                  "Mod+Shift+Right".move-column-right = action;
                  "Mod+Shift+H".move-column-left = action;
                  "Mod+Shift+J".move-window-down = action;
                  "Mod+Shift+K".move-window-up = action;
                  "Mod+Shift+L".move-column-right = action;

                  "Mod+Ctrl+Left".focus-monitor-left = action;
                  "Mod+Ctrl+Down".focus-monitor-down = action;
                  "Mod+Ctrl+Up".focus-monitor-up = action;
                  "Mod+Ctrl+Right".focus-monitor-right = action;
                  "Mod+Ctrl+H".focus-monitor-left = action;
                  "Mod+Ctrl+J".focus-monitor-down = action;
                  "Mod+Ctrl+K".focus-monitor-up = action;
                  "Mod+Ctrl+L".focus-monitor-right = action;

                  "Mod+Ctrl+Shift+Left".move-window-to-monitor-left = action;
                  "Mod+Ctrl+Shift+Down".move-window-to-monitor-down = action;
                  "Mod+Ctrl+Shift+Up".move-window-to-monitor-up = action;
                  "Mod+Ctrl+Shift+Right".move-window-to-monitor-right = action;
                  "Mod+Ctrl+Shift+H".move-window-to-monitor-left = action;
                  "Mod+Ctrl+Shift+J".move-window-to-monitor-down = action;
                  "Mod+Ctrl+Shift+K".move-window-to-monitor-up = action;
                  "Mod+Ctrl+Shift+L".move-window-to-monitor-right = action;

                  "Mod+Page_Down".focus-workspace-down = action;
                  "Mod+Page_Up".focus-workspace-up = action;
                  "Mod+Shift+Page_Down".move-column-to-workspace-down = action;
                  "Mod+Shift+Page_Up".move-column-to-workspace-up = action;

                  "Mod+R".switch-preset-column-width = action;
                  "Mod+F".maximize-column = action;
                  "Mod+Shift+F".fullscreen-window = action;
                  "Mod+Alt+F".toggle-window-floating = action;
                  "Mod+Space" = _: {
                    props.repeat = false;
                    content.spawn = whisperDictation;
                  };
                  "Mod+O".toggle-overview = action;

                  "Print".screenshot = action;
                  "Mod+Shift+S".screenshot = action;
                  "Ctrl+Shift+S".spawn-sh = "${noctalia} ipc call plugin:capture open";
                  "Ctrl+Print".screenshot-screen = action;
                  "Alt+Print".screenshot-window = action;

                  "XF86AudioRaiseVolume".spawn-sh = "${noctalia} ipc call volume increase";
                  "XF86AudioLowerVolume".spawn-sh = "${noctalia} ipc call volume decrease";
                  "XF86AudioMute".spawn-sh = "${noctalia} ipc call volume muteOutput";
                  "XF86AudioMicMute".spawn-sh = "${noctalia} ipc call volume muteInput";
                  "XF86MonBrightnessUp".spawn-sh = "${noctalia} ipc call brightness increase";
                  "XF86MonBrightnessDown".spawn-sh = "${noctalia} ipc call brightness decrease";
                }
                // workspaceBinds;
            };
          };
        in
        wrappedNiri.overrideAttrs (old: {
          postBuild = (old.postBuild or "") + ''
            sessionScript="$out/bin/niri-session"
            if [ -L "$sessionScript" ]; then
              sessionScriptSource="$(readlink -f "$sessionScript")"
              rm "$sessionScript"
              substitute "$sessionScriptSource" "$sessionScript" \
                --replace-fail \
                  'systemctl --user import-environment' \
                  'systemctl --user import-environment $(printenv | cut -d= -f1 | tr "\n" " ")'
              chmod +x "$sessionScript"
            fi
          '';
        });
    };
}
