{
  flake.nixosModules.workstationDesktop =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        alsa-lib
        atk
        brightnessctl
        bruno
        cpu-x
        drawio
        libreoffice
        localsend
        ntfs3g
        xmind
        arduino-ide
        policycoreutils
        ladybird
        qalculate-gtk
        speedtest
        # veracrypt
        gparted
        wl-clipboard
      ];
    };
}
