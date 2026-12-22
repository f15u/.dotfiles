{
  flake.modules.nixos.pipewire = {pkgs, ...}: {
    # Disable PulseAudio completely (redundant with Pipewire)
    services.pulseaudio.enable = false;

    # Enable rtkit for real-time scheduling
    security.rtkit.enable = true;

    # Enable Pipewire with all features
    services.pipewire = {
      enable = true;

      # Enable ALSA support for legacy applications
      alsa.enable = true;
      alsa.support32Bit = true;

      # Enable PulseAudio compatibility layer
      pulse.enable = true;

      # Use WirePlumber as the session manager (default and recommended)
      wireplumber.enable = true;
    };

    # pactl CLI for pipewire-pulse; pw-jack wrapper for JACK clients
    environment.systemPackages = [pkgs.pulseaudio pkgs.pipewire.jack];

    # Ensure systemd user services for audio are properly configured
    systemd.user.services.pipewire.wantedBy = ["default.target"];
    systemd.user.services.pipewire-pulse.wantedBy = ["default.target"];
    systemd.user.services.wireplumber.wantedBy = ["pipewire.service"];
  };
}
