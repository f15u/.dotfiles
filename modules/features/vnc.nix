{
  flake.modules.nixos.vnc = {pkgs, ...}: {
    environment.systemPackages = [pkgs.x11vnc];

    systemd.user.services.x11vnc = {
      description = "x11vnc server for the running X session";
      wantedBy = ["default.target"];
      unitConfig.ConditionPathExists = "%h/.vnc/passwd";
      serviceConfig = {
        ExecStart = "${pkgs.x11vnc}/bin/x11vnc -display :0 -auth %h/.Xauthority -localhost -rfbauth %h/.vnc/passwd -rfbport 5900 -forever -shared -noxdamage";
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
