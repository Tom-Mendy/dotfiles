{ inputs, ... }:
{
  config = {
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];

    perSystem =
      { lib, system, ... }:
      let
        # Single shared nixpkgs instances for everything under perSystem and
        # moduleWithSystem (wrappers, devShell, formatter, unstable packages):
        # allowUnfree on, so no module needs its own `import nixpkgs`.
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        unstable = import inputs.nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      in
      {
        _module.args = {
          inherit pkgs unstable;
        };

        devShells.default = pkgs.mkShellNoCC {
          packages = with pkgs; [
            git
            shellcheck
            zsh
          ];
        };

        formatter = pkgs.writeShellApplication {
          name = "dotfiles-nixfmt";
          text = ''
            if [ "$#" -gt 0 ]; then
              exec ${lib.getExe pkgs.nixfmt} "$@"
            fi

            ${lib.getExe pkgs.fd} \
              --extension nix \
              --type f \
              --hidden \
              --exclude .git \
              --exec ${lib.getExe pkgs.nixfmt} {}
          '';
        };
      };
  };
}
