{
  flake.modules.nixos.tuning = {
    boot.kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
    };

    zramSwap.enable = true;

    systemd.oomd.enable = false;

    services.earlyoom = {
      enable = true;
      freeMemThreshold = 5;
    };

    services.journald.settings.Journal.SystemMaxUse = "500M";
  };
}
