{ moduleWithSystem, ... }:
{
  flake.nixosModules.ai = moduleWithSystem (
    { unstable, ... }:
    _: {
      environment.systemPackages = with unstable; [
        codex
        antigravity-cli
        opencode
        t3code
      ];
    }
  );
}
