{
  flake.nixosModules.nixSettings =
    { config, ... }:
    let
      username = config.dotfiles.username;
    in
    {
      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Download instead of building: CUDA-enabled derivations (whisper-cpp,
        # etc.) are generally NOT in cache.nixos.org but ARE in the official
        # CUDA cache. nix-community covers zen-browser, helium,
        # wrapper-modules and other community flakes.
        # NOTE: trusted-public-keys overrides the default, so the official
        # cache key must be listed explicitly.
        substituters = [
          "https://cache.nixos.org/"
          "https://cache.nixos-cuda.org"
          "https://nix-community.cachix.org"
          "https://noctalia.cachix.org"
        ];
        trusted-public-keys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        ];
        auto-optimise-store = true;
        connect-timeout = 5;
        fallback = true;
        # Your own `nix build/run/develop` calls consult the extra
        # substituters too (without this, flake nixConfig caches are ignored
        # with "you are not a trusted user" warnings).
        trusted-users = [
          "root"
          username
        ];
        # Never die mid-build with ENOSPC: CUDA + Android + kernels make for
        # a very large store. GC kicks in below 5G free until 20G is free.
        min-free = "5G";
        max-free = "20G";
      };

      nix.gc = {
        automatic = true;
        dates = "weekly";
        persistent = true;
        options = "--delete-older-than 14d";
      };

      nixpkgs.config.allowUnfree = true;
    };
}
