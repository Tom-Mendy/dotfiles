{ ... }:
{
  flake.nixosModules.containers =
    {
      pkgs,
      ...
    }:
    {
      virtualisation = {
        containers = {
          enable = true;
          containersConf.settings.engine.compose_warning_logs = false;
          registries.settings.unqualified-search-registries = [ "docker.io" ];
        };
        podman = {
          enable = true;
          # Create a `docker` alias for podman, to use it as a drop-in replacement
          dockerCompat = true;
          defaultNetwork.settings.dns_enabled = true;
        };
      };

      # Point Docker clients (docker-compose, Testcontainers, etc.) to the rootless Podman socket
      environment.sessionVariables.DOCKER_HOST = "unix://\${XDG_RUNTIME_DIR}/podman/podman.sock";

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
