{ pkgs, ... }:

let
  # documentation.doc.enable (on by default) adds "doc" to
  # environment.extraOutputsToInstall, and buildEnv resolves that with
  # `drv ? doc`. Python exposes its docs as a passthru `doc` derivation
  # (not an output), so it gets pulled into the system closure -- and it
  # fails to build with the current sphinx/docutils. Drop only that
  # passthru so the interpreters themselves build as usual.
  withoutDocs =
    p:
    p.overrideAttrs (old: {
      passthru = builtins.removeAttrs (old.passthru or { }) [ "doc" ];
    });
in
{
  services.openssh = {
    enable = true;
    settings = {
      LogLevel = "VERBOSE";
      ClientAliveInterval = 25;
      ClientAliveCountMax = 3;
    };
  };

  services.fail2ban = {
    enable = true;
    maxretry = 3;
    bantime = "24h";
  };

  services.blueman.enable = true;

  virtualisation.docker = {
    enable = true;
    autoPrune.enable = true;
  };

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      corefonts
      vista-fonts
      liberation_ttf
      carlito
      caladea
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      aileron
    ];
  };

  # extraFontPackages defaults to config.fonts.packages, so everything above
  # is baked into the app's sandboxed /usr/share/fonts automatically.
  programs.onlyoffice.enable = true;

  environment.systemPackages = with pkgs; [
    (withoutDocs python311)
    (withoutDocs python313)
    (withoutDocs python315)
    xinit
    sops
    age
    ncdu
    ssh-to-age
    jq
    zapret
    _7zip-zstd-rar
    xarchiver
    thunar-archive-plugin
    xfce4-pulseaudio-plugin
    ddcutil
    caligula
  ];
}
