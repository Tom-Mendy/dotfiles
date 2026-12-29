{ inputs, ... }:
{
  flake.nixosModules.nixSettings =
    { config, lib, ... }:
    let
      username = config.dotfiles.username;
      ncroPort = 18080;
      # Single source of truth for upstream binary caches.
      # Lower priority number breaks latency ties (within 10%) in ncro.
      upstreams = [
        # Core & general ecosystem caches
        {
          url = "https://cache.nixos.org";
          priority = 10;
          public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
        }
        {
          url = "https://cache.nixos-cuda.org";
          priority = 20;
          public_key = "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=";
        }
        {
          url = "https://nix-community.cachix.org";
          priority = 30;
          public_key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
        }
        {
          url = "https://cache.numtide.com";
          priority = 35;
          public_key = "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=";
        }
        {
          url = "https://numtide.cachix.org";
          priority = 40;
          public_key = "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE=";
        }
        {
          url = "https://nixpkgs-unfree.cachix.org";
          priority = 45;
          public_key = "nixpkgs-unfree.cachix.org-1:hqvoInulhbV4nJ9yJOEr+4wxhDV4xq2d1DK7S6Nj6rs=";
        }

        # Desktop, dev, gaming & AI ecosystem caches
        {
          url = "https://devenv.cachix.org";
          priority = 50;
          public_key = "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=";
        }
        {
          url = "https://noctalia.cachix.org";
          priority = 55;
          public_key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
        }
        {
          url = "https://niri.cachix.org";
          priority = 60;
          public_key = "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=";
        }
        {
          url = "https://nixpkgs-wayland.cachix.org";
          priority = 65;
          public_key = "nixpkgs-wayland.cachix.org-1:3lwxaILxMRkVhehr5StQprHdEo4IrE8sRho9R9HOLYA=";
        }
        {
          url = "https://ghostty.cachix.org";
          priority = 70;
          public_key = "ghostty.cachix.org-1:QB389yTa6gTyneehvqG58y0WnHjQOqgnA+wBnpWWxns=";
        }
        {
          url = "https://nix-gaming.cachix.org";
          priority = 75;
          public_key = "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4=";
        }
        {
          url = "https://ai.cachix.org";
          priority = 80;
          public_key = "ai.cachix.org-1:N9dzRK+alWwoKXQlnn0H6aUx0lU/mspIoz8hMvGvbbc=";
        }
        {
          url = "https://pre-commit-hooks.cachix.org";
          priority = 85;
          public_key = "pre-commit-hooks.cachix.org-1:Pkk3Panw5AW24TOv6kz3PvLhlH8puAsJTBbOPmBo7Rc=";
        }
        {
          url = "https://crane.cachix.org";
          priority = 90;
          public_key = "crane.cachix.org-1:8Scfpmn9w+hGdXH/Q9tTLiYAE/2dnJYRJP7kl80GuRk=";
        }
        {
          url = "https://cachix.cachix.org";
          priority = 95;
          public_key = "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM=";
        }
      ];
    in
    {
      imports = [
        inputs.ncro.nixosModules.default
      ];

      # Parallel narinfo router across all configured binary caches with
      # EMA latency tracking and persistent SQLite route caching.
      services.ncro = {
        enable = lib.mkDefault true;
        port = lib.mkDefault ncroPort;
        socketActivation = lib.mkDefault true;
        settings = {
          inherit upstreams;
          fallback_cache = {
            enabled = true;
            url = "https://cache.nixos.org";
            public_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
          };
          logging.timestamps = false;
        };
      };

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Point Nix solely at ncro when enabled so it races all upstreams in
        # parallel instead of Nix querying them sequentially.
        substituters =
          if config.services.ncro.enable then
            lib.mkForce [ "http://localhost:${toString config.services.ncro.port}" ]
          else
            map (u: u.url) upstreams;
        # When ncro is enabled, services.ncro.addUpstreamPublicKeys (default true)
        # automatically appends all upstream and fallback_cache public keys.
        trusted-public-keys = lib.mkIf (!config.services.ncro.enable) (map (u: u.public_key) upstreams);
        # Avoid Nix pinning a stale compressed NAR extension (.nar.xz vs .nar.zst)
        # for 30 days when ncro switches upstream routes; ncro caches routes itself.
        narinfo-cache-positive-ttl = lib.mkIf config.services.ncro.enable 0;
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
