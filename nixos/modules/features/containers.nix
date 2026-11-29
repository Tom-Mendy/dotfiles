{ inputs, ... }:
{
  flake.nixosModules.containers =
    {
      lib,
      pkgs,
      username,
      ...
    }:
    {
      virtualisation = {
        containers.enable = true;
        docker = {
          enable = true;
          # Use the rootless mode - run Docker daemon as non-root user
          # rootless = {
          #   enable = true;
          #   setSocketVariable = true;
          # };
        };
        # podman = {
        #   enable = true;
        #   # Create a `docker` alias for podman, to use it as a drop-in replacement
        #   # dockerCompat = true;
        #   defaultNetwork.settings.dns_enabled = true;
        # };
      };

      users.users.${username}.extraGroups = lib.mkAfter [
        "docker"
        # "podman"
      ];

      environment.systemPackages = with pkgs; [
        argocd
        cri-tools
        dive
        fluxcd
        coder
        crane
        docker-compose
        # Hadolint 2.15.1 on 26.11 fails to build its spdx dependency.
        inputs.nixpkgs-26-05.legacyPackages.${stdenv.hostPlatform.system}.hadolint
        devcontainer
        kubeconform
        kubernetes-helm
        trivy
        kubectl
      ];
    };
}
