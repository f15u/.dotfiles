{
  flake.modules.nixos.hardening = {
    networking.firewall = {
      enable = true;
      allowPing = true;
      logRefusedConnections = false;
    };

    services.resolved.settings.Resolve = {
      LLMNR = "no";
      MulticastDNS = "no";
    };

    services.openssh.settings = {
      AllowUsers = ["root" "f15u"];
      AuthenticationMethods = "publickey";
      MaxAuthTries = 3;
      LoginGraceTime = 20;
      X11Forwarding = false;
    };
  };
}
