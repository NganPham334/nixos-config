{
  boot.tmp.cleanOnBoot = true;

  preservation = {
    enable = true;

    preserveAt."/persistent" = {
      # hide the mounts from showing up in thunar as devices
      commonMountOptions = [ "x-gvfs-hide" ];

      directories = [
        "/var/lib/bluetooth"
        "/var/lib/docker"
        "/var/lib/systemd/timers"
        "/var/log"
        "/etc/NetworkManager/system-connections"
        {
          directory = "/tmp";
          mode = "1777";
        }
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
      ];

      files = [
        {
          file = "/etc/machine-id";
          inInitrd = true;
        }
        {
          file = "/etc/ssh/ssh_host_ed25519_key";
          how = "symlink";
          inInitrd = true;
          configureParent = true;
        }
        {
          file = "/etc/ssh/ssh_host_ed25519_key.pub";
          how = "symlink";
          inInitrd = true;
          configureParent = true;
        }
      ];

      users.ngan = {
        directories = [
          ".ssh"
          ".config/mozilla"
          ".mozilla"
          "nixos-config"
          ".config/equibop/sessionData"
          "Desktop"
          "Documents"
          ".config/fcitx5/conf"
          ".config/faugus-launcher"
          ".local/share/faugus-launcher"
          ".local/state/faugus-launcher"
          "Faugus" # wine prefixes
          ".local/share/umu" # UMU Steam Linux Runtime + UMU-managed Proton
          ".local/share/Steam"
          ".steam"
          ".local/state/wireplumber"
          ".config/onlyoffice"
          ".local/share/onlyoffice"
          "Games"
          "repos"
          "Storage"
          ".local/share/opencode"
          ".local/state/opencode"
          ".cache/mesa_shader_cache" # without this ghostty is dog slow on first launch, even with the daemon
          ".cache/uv" # uv package/wheel cache
          ".config/chromium"
          ".config/obsidian"
        ];
      };
    };
  };
}
