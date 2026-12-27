{ moduleWithSystem, ... }:
{
  flake.nixosModules.nymVpn = moduleWithSystem (
    { self', ... }:
    { config, pkgs, ... }:
    let
      nymPkgs = import ./_packages.nix { inherit pkgs; };
    in
    {
      environment.systemPackages = [
        self'.packages.nym-vpn-core
        nymPkgs.nym-vpnd-polkit-policy
        self'.packages.nym-vpn-app
        nymPkgs.nym-vpn-desktop
        pkgs.xdg-utils
      ];

      networking.firewall.checkReversePath = "loose";
      security.polkit = {
        enable = true;

        extraConfig = ''
          polkit.addRule(function(action, subject) {
            if (action.id == "com.nymvpn.vpnd.unix-access" &&
                subject.user == "${config.dotfiles.username}") {
              return polkit.Result.YES;
            }
          });
        '';
      };

      systemd.services.nym-vpnd = {
        description = "nym-vpnd daemon";

        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];

        after = [
          "network-online.target"
        ];

        path = [
          pkgs.iproute2
          pkgs.iptables
          pkgs.nftables
          pkgs.coreutils
        ];

        startLimitBurst = 6;
        startLimitIntervalSec = 24;

        serviceConfig = {
          ExecStart = "${self'.packages.nym-vpn-core}/bin/nym-vpnd -v run-as-service";

          Restart = "always";
          RestartSec = 2;

          AmbientCapabilities = [
            "CAP_NET_ADMIN"
            "CAP_NET_RAW"
            "CAP_NET_BIND_SERVICE"
          ];

          CapabilityBoundingSet = [
            "CAP_NET_ADMIN"
            "CAP_NET_RAW"
            "CAP_NET_BIND_SERVICE"
          ];

          NoNewPrivileges = false;
          PrivateNetwork = false;
        };
      };

      xdg.mime.enable = true;

      xdg.mime.defaultApplications = {
        "x-scheme-handler/nymvpn" = "nym-vpn.desktop";
        "x-scheme-handler/nym-vpn" = "nym-vpn.desktop";
      };
    }
  );

  perSystem =
    { lib, pkgs, ... }:
    let
      nymPkgs = import ./_packages.nix { inherit pkgs; };
    in
    {
      packages = lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
        inherit (nymPkgs) nym-vpn-app nym-vpn-core;
      };
    };
}
