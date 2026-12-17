{
  flake.nixosModules.ai =
    {
      unstable,
      ...
    }:
    {
      environment.systemPackages = with unstable; [
        codex
        antigravity-cli
        antigravity-acp
        opencode
        t3code
      ];
    };
}
