{ ... }:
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
        containers = {
          enable = true;
          registries.settings.unqualified-search-registries = [ "docker.io" ];
        };
        podman = {
          enable = true;
          # Create a `docker` alias for podman, to use it as a drop-in replacement
          dockerCompat = true;
          # Expose the Podman socket at /var/run/docker.sock for docker-compose & Testcontainers
          dockerSocket.enable = true;
          defaultNetwork.settings.dns_enabled = true;
        };
      };

      users.users.${username}.extraGroups = lib.mkAfter [
        "podman"
      ];

      environment.systemPackages = with pkgs; [
        argocd
        cri-tools
        dive
        fluxcd
        coder
        crane
        docker-compose
        hadolint
        devcontainer
        kubeconform
        kubernetes-helm
        trivy
        kubectl
      ];
    };
}
