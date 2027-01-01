{
  moduleWithSystem,
  self,
  ...
}:
{
  flake.nixosModules.zephyrusG14Configuration = moduleWithSystem (
    { unstable, ... }:
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        ./_hardware.nix
      ]
      ++ (with self.nixosModules; [
        # System base & role profiles
        core
        networking
        dev
        workstation

        # Opt-in features
        ai
        # localAi
        gaming
        howdy
        neovim
        niri
        noctalia
        nymVpn
        rbw
        rog
        synologyBackup
        synologySftp
        # virtualisation
        whisperDictation
        zsh
      ]);

      networking.hostName = "zephyrusG14";

      nixpkgs.overlays = [
        (_final: prev: {
          # Python 3.14.11's scorer path needs to survive Sphinx changing directories.
          python3 =
            if prev.python3.version == "3.14.11" then
              prev.python3.overrideAttrs (old: {
                passthru = old.passthru // {
                  doc = old.passthru.doc.overrideAttrs (doc: {
                    postPatch = (doc.postPatch or "") + ''
                      substituteInPlace Doc/conf.py \
                        --replace-fail 'html_search_scorer = "tools/static/search_scorer.js"' \
                        'html_search_scorer = os.path.abspath("tools/static/search_scorer.js")'
                    '';
                  });
                };
              })
            else
              prev.python3;
        })
      ];

      boot = {
        loader.systemd-boot.enable = true;
        loader.systemd-boot.configurationLimit = 10;
        loader.efi.canTouchEfiVariables = true;
        # Use unstable for a current kernel and compatible NVIDIA driver.
        kernelPackages = unstable.linuxPackages_latest;
        kernel.sysctl = {
          # Bound writeback batches during large Steam updates on Btrfs.
          # Percentage defaults allow several GiB of pending writes on 32 GiB RAM.
          "vm.dirty_background_bytes" = 64 * 1024 * 1024;
          "vm.dirty_bytes" = 256 * 1024 * 1024;
        };
      };

      systemd.services.rtsx-pci-sleep = {
        description = "Unload Realtek card reader before sleep";
        requiredBy = [ "sleep.target" ];
        before = [ "sleep.target" ];
        unitConfig.StopWhenUnneeded = true;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pkgs.kmod}/bin/modprobe -r rtsx_pci_sdmmc rtsx_pci";
          ExecStop = "${pkgs.kmod}/bin/modprobe rtsx_pci_sdmmc";
        };
      };

      # The dual-boot layout intentionally has no persistent swap device.
      # Keep hibernation unavailable until a dedicated swapfile/partition and
      # matching resume configuration are added.
      systemd.sleep.settings.Sleep.AllowHibernation = false;

      # DisplayPort audio also uses the ALSA HDMI sink names.
      services.pipewire.wireplumber.extraConfig."60-display-audio" = {
        "monitor.alsa.rules" = [
          {
            matches = [
              {
                "media.class" = "Audio/Sink";
                "node.name" = "~alsa_output.*[.]hdmi.*";
              }
            ];
            actions.update-props."priority.session" = 1400;
          }
        ];
      };

      services.fstrim.enable = true;

      services.btrfs.autoScrub = {
        enable = true;
        fileSystems = [ "/" ];
        interval = "monthly";
      };

      users.users.${config.dotfiles.username}.extraGroups = lib.mkAfter [ "dialout" ];

      hardware.graphics.enable = true;
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/70-holtek-serial-uaccess.rules" ''
          SUBSYSTEM=="tty", KERNEL=="ttyACM[0-9]*", ATTRS{idVendor}=="04d9", ATTRS{idProduct}=="b534", TAG+="uaccess"
        '')
      ];
      services.udev.extraRules = ''
        # Kyber regulates queue depth to target low read/write latency under load.
        ACTION=="add|change", SUBSYSTEM=="block", KERNEL=="nvme[0-9]*n[0-9]*", ENV{DEVTYPE}=="disk", ATTR{queue/scheduler}="kyber"
        ACTION=="add", SUBSYSTEM=="sound", KERNEL=="controlC*", ATTRS{idVendor}=="03f0", ATTRS{idProduct}=="0294", RUN+="${pkgs.alsa-utils}/bin/amixer -q -c S sset Mic playback mute"
      '';

      services.xserver.videoDrivers = [
        "amdgpu"
        "nvidia"
      ];
      hardware.nvidia = {
        # Build the NVIDIA module for the selected kernel.
        package = config.boot.kernelPackages.nvidiaPackages.latest;
        open = true;
        powerManagement.enable = true;
        prime = {
          nvidiaBusId = "PCI:100@0:0:0";
          amdgpuBusId = "PCI:101@0:0:0";
        };
      };

      services.cardwired = {
        enable = true;
        # Linux 7.4 added an idmap argument to inode_permission; requires cardwire >= 0.12.4.
        package = unstable.cardwire;
        settings = {
          auto_apply_gpu_state = true;
          # Nvidia blocking is still experimental in Cardwire.
          experimental_nvidia_block = true;
          # Keep the NVIDIA-wired external display available on battery too.
          battery_auto_switch = false;
          battery_auto_switch_mode = "integrated";
        };
      };

      services.howdy.settings.video.device_path = "/dev/video2";

      system.stateVersion = "26.05";
    }
  );
}
