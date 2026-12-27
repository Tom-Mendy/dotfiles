{ moduleWithSystem, ... }:
{
  flake.nixosModules.ai = moduleWithSystem (
    { unstable, ... }:
    _: {
      environment.systemPackages = with unstable; [
        codex
        antigravity-cli
        antigravity-acp
        opencode
        t3code
      ];
    }
  );
}
