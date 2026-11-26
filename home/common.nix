{ pkgs, inputs, ... }:
let
  # stock layout minus panel-2 and its plugins (11-18)
  panelDefault =
    pkgs.runCommand "xfce4-panel-default.xml" { nativeBuildInputs = [ pkgs.xmlstarlet ]; }
      ''
        xmlstarlet ed \
          -d '//property[@name="panels"]/value[@value="2"]' \
          -d '//property[@name="panels"]/property[@name="panel-2"]' \
          -d '//property[@name="plugins"]/property[number(substring-after(@name,"plugin-")) >= 11]' \
          \
          -a '//property[@name="panel-1"]/property[@name="plugin-ids"]/value[@value="7"]' \
             -t elem -n newvalue -v "" \
          -i '//newvalue' -t attr -n type  -v int \
          -i '//newvalue' -t attr -n value -v 11 \
          -r '//newvalue' -v value \
          \
          -s '//property[@name="plugins"]' -t elem -n newplugin -v "" \
          -i '//newplugin' -t attr -n name  -v plugin-11 \
          -i '//newplugin' -t attr -n type  -v string \
          -i '//newplugin' -t attr -n value -v pulseaudio \
          -r '//newplugin' -v property \
          ${pkgs.xfce4-panel}/etc/xdg/xfce4/panel/default.xml > $out

        # fail the build if the deletion didn't work
        if grep -q 'panel-2' $out; then echo "panel-2 still present" >&2; exit 1; fi
        grep -q 'value="pulseaudio"' $out || { echo "pulseaudio plugin missing" >&2; exit 1; }
      '';

  keyboardShortcuts = pkgs.writeShellScript "keyboard-shortcuts" ''
    sleep 5
    xfconf-query() { ${pkgs.xfconf}/bin/xfconf-query "$@"; }
    xfconf-query -c xfce4-keyboard-shortcuts -n -t string -p '/commands/custom/<Primary>space' -s 'fcitx5-remote -t'
    xfconf-query -c xfce4-keyboard-shortcuts -p '/commands/custom/<Primary><Alt>t' -s 'ghostty +new-window'
    for i in 1 2 3 4 5 6; do
      xfconf-query -c xfce4-keyboard-shortcuts -n -t string -p "/xfwm4/custom/<Super>$i" -s "workspace_''${i}_key"
      xfconf-query -c xfce4-keyboard-shortcuts -n -t string -p "/xfwm4/custom/<Super><Shift>$i" -s "move_window_workspace_''${i}_key"
    done
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
      xfconf-query -c xfce4-keyboard-shortcuts -n -t string -p "/xfwm4/custom/<Primary>F$i" -s ""
    done
  '';
in
{
  programs.uv = {
    enable = true;
    settings = {
      python-downloads = "never";
      python-preference = "only-system";
    };
  };

  programs.firefox.enable = true;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "application/pdf" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
      "x-scheme-handler/obsidian" = "md.obsidian.Obsidian.desktop";
    };
  };

  xdg.configFile."xfce4/helpers.rc".text = ''
    WebBrowser=firefox
  '';

  home.packages = [
    # chromium comes from the pinned nixpkgs-mv2 (MV2 extensions), whose glib is
    # older than the system's, so GTK refuses to load the system fcitx5 immodule
    # (no Vietnamese input in chromium at all). Ship an immodule built from the
    # same pin and point GTK at it.
    (let
      mv2 = inputs.nixpkgs-mv2.legacyPackages.x86_64-linux;
      gtkImModules = pkgs.runCommand "gtk-immodules-mv2" { } ''
        GTK_PATH=${mv2.fcitx5-gtk}/lib/gtk-3.0 \
          ${mv2.gtk3.dev}/bin/gtk-query-immodules-3.0 > $out
      '';
    in
    pkgs.symlinkJoin {
      name = "chromium";
      paths = [
        (mv2.chromium.override {
          commandLineArgs = "--password-store=basic --disable-features=ExtensionManifestV2Disabled,ExtensionManifestV2Unsupported --enable-features=AllowLegacyMV2Extensions";
        })
      ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/chromium --set GTK_IM_MODULE_FILE ${gtkImModules}
      '';
    })
  ];

  programs.ghostty = {
    enable = true;
    settings = {
      gtk-single-instance = true;
      quit-after-last-window-closed = false;
      window-padding-balance = true;
      window-padding-color = "extend";
    };
  };

  xdg.configFile."systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
    "${pkgs.ghostty}/share/systemd/user/app-com.mitchellh.ghostty.service";

  xfconf.settings = {

    displays = {
      "ActiveProfile" = "Default";
      "Default/HDMI-1" = "Acer 24\"";
      "Default/HDMI-1/Active" = true;
      "Default/HDMI-1/EDID" = "5980c187d56c2f8f8db565d9eab38aaef15d5bf5";
      "Default/HDMI-1/DuplicateEDID" = false;
      "Default/HDMI-1/Resolution" = "1920x1080";
      "Default/HDMI-1/RefreshRate" = 120.0;
      "Default/HDMI-1/ModeFlags" = 5;
      "Default/HDMI-1/Rotation" = 0;
      "Default/HDMI-1/Reflection" = "0";
      "Default/HDMI-1/Primary" = false;
      "Default/HDMI-1/Scale" = 1.0;
      "Default/HDMI-1/Position/X" = 0;
      "Default/HDMI-1/Position/Y" = 0;
    };

    xsettings = {
      "Net/ThemeName" = "Adwaita-dark";
      "Net/IconThemeName" = "Rodent"; # theme package must be installed
    };

    xfce4-power-manager = {
      "xfce4-power-manager/dpms-on-ac-sleep" = 0;
      "xfce4-power-manager/dpms-on-ac-off" = 4;
      "xfce4-power-manager/show-tray-icon" = true;
    };

    xfwm4 = {
      "general/wrap_windows" = false;
      "general/activate_action" = "switch";
      "general/workspace_count" = 6;
    };

    # flat accel profile = no mouse acceleration (libinput takes [adaptive flat])
    pointers = {
      "Logitech_USB_Optical_Mouse/Properties/libinput_Accel_Profile_Enabled" = [
        0
        1
      ];
      "Logitech_G304/Properties/libinput_Accel_Profile_Enabled" = [
        0
        1
      ];
    };

    xfce4-desktop = {
      "desktop-icons/file-icons/show-removable" = false;
    };

    thunar = {
      "last-view" = "ThunarDetailsView";
      "last-icon-view-zoom-level" = "THUNAR_ZOOM_LEVEL_100_PERCENT";
      "last-details-view-zoom-level" = "THUNAR_ZOOM_LEVEL_38_PERCENT";
      "last-details-view-column-widths" = "50,50,277,50,50,50,50,50,333,50,50,72,50,141";
      "last-details-view-visible-columns" =
        "THUNAR_COLUMN_DATE_MODIFIED,THUNAR_COLUMN_NAME,THUNAR_COLUMN_SIZE";

      "last-window-width" = 853;
      "last-window-height" = 584;
      "last-window-maximized" = false;
      "last-separator-position" = 170;
    };

    xfce4-screensaver = {
      "saver/enabled" = false;
      "lock/saver-activation/enabled" = false;
    };
  };

  xdg.configFile."xfce4/panel/default.xml".source = panelDefault;

  xdg.configFile."autostart/keyboard-shortcuts.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=keyboard shortcuts
    Exec=${keyboardShortcuts}
  '';

  home.stateVersion = "26.05";
}
