{
  flake.nixosModules.devExtra =
    { pkgs, ... }:
    {
      programs.devenv = {
        enable = true;
        enableBashIntegration = true;
        enableFishIntegration = true;
        enableNushellIntegration = true;
        enableZshIntegration = true;
      };

      environment.systemPackages = (
        with pkgs;
        [
          codespell
          openssl
          nfs-utils
          arp-scan
          gitleaks
          k6
          tailwindcss_4
          python3Packages.distlib
          python3Packages.libtmux
          terraform
          forgejo-cli
          rumdl
          nil
          sqlite
          wrkflw
          nixd
        ]
      );

    };
}
