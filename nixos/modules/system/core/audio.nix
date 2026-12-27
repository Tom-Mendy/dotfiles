{
  flake.nixosModules.audio = {
    # Printing disabled: no printer on this laptop, and CUPS +
    # gutenprint + ghostscript is a heavy closure. Re-enable if needed.
    services.printing.enable = false;
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };
}
