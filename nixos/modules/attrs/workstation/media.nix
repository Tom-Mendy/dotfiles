{ moduleWithSystem, ... }:
{
  flake.nixosModules.workstationMedia = moduleWithSystem (
    { inputs', ... }:
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        dav1d
        (inputs'.drift.packages.default.overrideAttrs (_: {
          # The upstream playlist test fails in the Nix build sandbox.
          doCheck = false;
        }))
        ffmpeg
        termusic
        vlc
        mpv
      ];
    }
  );
}
