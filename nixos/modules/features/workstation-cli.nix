{
  flake.nixosModules.workstationCli =
    { pkgs, ... }:
    {
      services.tailscale.enable = true;
      # Apply this to both the standalone command and consumers such as mpv.
      # Deno's rusty-v8 fails during GN generation on the current Nixpkgs pin.
      nixpkgs.overlays = [
        (final: prev: {
          yt-dlp = (prev.yt-dlp.override { jsRuntime = final.nodejs; }).overrideAttrs (old: {
            makeWrapperArgs = (old.makeWrapperArgs or [ ]) ++ [
              "--add-flags"
              "--js-runtimes=node"
            ];
          });
        })
      ];
      environment.systemPackages = with pkgs; [
        axel
        # NOTE: do NOT re-enable cudaSupport/rocmSupport here without a
        # personal binary cache: any .override changes the derivation hash,
        # so the official cache can no longer be used and btop (+ its CUDA
        # closure) gets rebuilt locally on every bump.
        btop-cuda
        busybox
        curl
        android-tools
        dig
        dust
        eza
        openbao
        kanidm_1_12
        fastfetch
        file
        htop
        hyperfine
        inxi
        iw
        killall
        lshw
        man
        man-pages
        moreutils
        rocmPackages.rocm-smi
        smartmontools
        stow
        talosctl
        yt-dlp
        textpieces
        tokei
        unzip
        vim
        wget
        wirelesstools
        yq
        zip
      ];
    };
}
