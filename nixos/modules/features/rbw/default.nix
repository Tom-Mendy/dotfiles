{ moduleWithSystem, ... }:
{
  flake.nixosModules.rbw = moduleWithSystem (
    { self', ... }:
    { pkgs, ... }:
    {
      # pam_env runs before pam_systemd creates XDG_RUNTIME_DIR. Resolve it
      # in the login shell and the user service manager instead.
      environment.variables.SSH_AUTH_SOCK = "\${XDG_RUNTIME_DIR}/rbw/ssh-agent-socket";
      environment.etc."environment.d/60-rbw.conf".text = ''
        SSH_AUTH_SOCK=''${XDG_RUNTIME_DIR}/rbw/ssh-agent-socket
      '';

      environment.systemPackages = [
        pkgs.pinentry-gnome3
        pkgs.rbw
        self'.packages.rbw-copy-sensitive
      ];
    }
  );

  perSystem =
    { pkgs, ... }:
    {
      packages.rbw-copy-sensitive = pkgs.writeShellApplication {
        name = "rbw-copy-sensitive";
        runtimeInputs = [
          pkgs.rbw
          pkgs.wl-clipboard
        ];
        text = ''
          if [ "$#" -ne 2 ]; then
            echo "usage: rbw-copy-sensitive <password|username|otp> <entry-id>" >&2
            exit 2
          fi

          kind="$1"
          entry_id="$2"

          case "$kind" in
            password)
              rbw get "$entry_id"
              ;;
            username)
              rbw get --field username "$entry_id"
              ;;
            otp)
              rbw code "$entry_id"
              ;;
            *)
              echo "unsupported rbw field: $kind" >&2
              exit 2
              ;;
          esac | wl-copy --sensitive --trim-newline
        '';
      };
    };
}
