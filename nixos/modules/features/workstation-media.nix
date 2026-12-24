{ inputs, ... }:
{
  flake.nixosModules.workstationMedia =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        dav1d
        (inputs.drift.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (_: {
          # The upstream playlist test fails in the Nix build sandbox.
          doCheck = false;
        }))
        ffmpeg
        termusic
        vlc
        mpv
      ];
    };
}
