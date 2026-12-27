{ self, ... }:
{
  flake.nixosModules.workstation =
    { pkgs, ... }:
    {
      imports = with self.nixosModules; [
        audio
        theming
        workstationCli
        workstationCommunication
        workstationDesktop
        workstationDevApps
        workstationMedia
      ];

      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      programs.appimage = {
        enable = true;
        binfmt = true;
      };

      networking.firewall = {
        enable = true;
        allowedTCPPorts = [
          3773 # T3 Code LAN
          53317 # LocalSend
        ];
        allowedUDPPorts = [ 53317 ];
      };

      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };

      fonts = {
        enableDefaultPackages = true;
        packages = with pkgs; [
          font-awesome
          nerd-fonts.fira-code
          nerd-fonts.jetbrains-mono
          nerd-fonts.symbols-only
          noto-fonts
          noto-fonts-cjk-sans
          noto-fonts-color-emoji
          open-sans
          source-han-sans
        ];
        fontconfig.defaultFonts = {
          serif = [ "Noto Serif" ];
          sansSerif = [
            "Open Sans"
            "Source Han Sans"
          ];
          emoji = [ "Noto Color Emoji" ];
        };
      };
    };
}
