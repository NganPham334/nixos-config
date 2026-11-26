{
  osConfig,
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  syncthing = lib.getExe config.services.syncthing.package;
  folderId = "6nhkt-m4tcn";
  idFile = osConfig.sops.secrets.central_syncthing_id.path;

  setupIntroducer = pkgs.writeShellScript "syncthing-introducer-setup" ''
    set -eu
    export PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.gnugrep
      ]
    }:$PATH

    ID="$(cat ${idFile})"

    # wait for the Syncthing API to come up
    for _ in $(seq 1 30); do
      ${syncthing} cli show system >/dev/null 2>&1 && break
      sleep 2
    done

    # add the introducer device if it isn't there yet
    if ! ${syncthing} cli config devices list | grep -qx "$ID"; then
      ${syncthing} cli config devices add --device-id "$ID" --name central --introducer
    fi

    # share the folder with it if it isn't already
    if ! ${syncthing} cli config folders ${folderId} devices list | grep -qx "$ID"; then
      ${syncthing} cli config folders ${folderId} devices add --device-id "$ID"
    fi
  '';

  opencode-wrapped = pkgs.writeShellScriptBin "opencode" ''
    if ! XPROX_KEY="$(sudo cat "${osConfig.sops.secrets.xprox_key.path}")"; then
      echo "Error: Failed to read xprox_key" >&2
      exit 1
    fi

    export XPROX_KEY
    exec ${pkgs.opencode}/bin/opencode "$@"
  '';
in
{
  imports = [
    inputs.nixcord.homeModules.nixcord
    ./vscode.nix
  ];

  home.packages = with pkgs; [
    nixd
    keepassxc
    fastfetch
    btop
    gcr_3
    protontricks
    faugus-launcher
    mangohud
    gamescope
    redshift
    texstudio
    texlive.combined.scheme-full
    poppler-utils
  ];

  programs.nixcord = {
    enable = true;
    discord.enable = false;

    config.plugins =
      lib.genAttrs [
        "addAttachments"
        "alwaysTrust"
        "betterUploadButton"
        "biggerStreamPreview"
        "callTimer"
        "clearUrls"
        "copyFileContents"
        "directFileDownload"
        "disableCallIdle"
        "fixCodeblockGap"
        "fixImagesQuality"
        "fixSpotifyEmbeds"
        "fixYoutubeEmbeds"
        "forceOwnerCrown"
        "fullSearchContext"
        "iLoveSpam"
        "jumpToTop"
        "mentionAvatars"
        "messageLogger"
        "noF1"
        "noMiddleClickPaste"
        "noReplyMention"
        "noUnblockToJump"
        "quickReply"
        "reverseImageSearch"
        "roleColorEverywhere"
        "typingIndicator"
        "typingTweaks"
        "unsuppressEmbeds"
        "validReply"
        "voiceChatDoubleClick"
        "voiceDownload"
        "voiceMessages"
        "webScreenShareFixes"
        "youtubeAdblock"
      ] (lib.const { enable = true; })
      // {
        fakeNitro = {
          enable = true;
          transformEmojis = false;
          transformStickers = false;
          useHyperLinks = false;
        };
        notificationVolume = {
          enable = true;
          notificationVolume = 70.0;
        };
        viewIcons = {
          enable = true;
          imgSize = "4096";
        };
        volumeBooster = {
          enable = true;
          multiplier = 3.0;
        };
      };

    equibop = {
      enable = true;

      settings = {
        hardwareVideoAcceleration = true;
        staticTitle = true;
        customTitleBar = false;
        tray = false;
        minimizeToTray = false;
      };

      state = {
        firstLaunch = false;

        windowBounds = {
          x = 310;
          y = 214;
          width = 1325;
          height = 621;
        };

        maximized = false;
        minimized = false;
      };
    };
  };

  programs.obsidian.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user.name = "NganPham334";
      user.email = "189833900+NganPham334@users.noreply.github.com";
      init.defaultBranch = "main";
      url."git@github.com:".insteadOf = "https://github.com/";
    };
  };

  services.syncthing = {
    enable = true;
    cert = osConfig.sops.secrets.syncthing_cert.path;
    key = osConfig.sops.secrets.syncthing_key.path;

    overrideFolders = true;
    overrideDevices = false; # keep devices the introducer adds

    settings = {
      folders.${folderId} = {
        id = folderId;
        label = "Sink";
        path = "/home/ngan/Storage/Sink";
        devices = [ ]; # added by autostart after login
      };

      options = {
        urAccepted = 3;
        urSeen = 3;
      };
    };
  };

  systemd.user.services.syncthing-introducer-setup = {
    Unit = {
      Description = "Add Syncthing introducer";
      Wants = [ "syncthing.service" ];
      After = [
        "syncthing.service"
        "syncthing-init.service"
      ];
      PartOf = [ "syncthing.service" ];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true; # PartOf only restarts units that are active
      ExecStart = "${setupIntroducer}";
    };
    Install.WantedBy = [ "default.target" ];
  };

  services.devilspie2 = {
    enable = true;
    config = ''
      local function is_chromium()
        local app = (get_application_name() or ""):lower()
        local class = (get_window_class() or ""):lower()
        return app:find("chrom", 1, true) ~= nil or class:find("chrom", 1, true) ~= nil
      end

      if is_chromium() then
        set_window_workspace(6)
      end
    '';
  };

  services.ssh-agent.enable = true;

  systemd.user.services.ssh-agent.Service.Environment = [
    "SSH_ASKPASS=${pkgs.gcr_3}/libexec/gcr-ssh-askpass"
    "SSH_ASKPASS_REQUIRE=force"
  ];

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        identityFile = osConfig.sops.secrets.ngan_ssh_key.path;
        identitiesOnly = true;
        addKeysToAgent = "confirm";
      };
    };
  };

  programs.opencode = {
    enable = true;
    package = opencode-wrapped;

    settings = {
      model = "xprox/mimo-v2.6-pro";
      default_agent = "plan";
      lsp = true;

      agents = {
        plan.model = "xprox/mimo-v2.6-pro";
        build.model = "xprox/mimo-v2.6-pro";

        general.model = "xprox/mimo-v2.6-flash";
        explore.model = "xprox/mimo-v2.6-flash";
        title.model = "xprox/mimo-v2.6-flash";

        compaction.model = "xprox/mimo-v2.6-pro";
        summary.model = "xprox/mimo-v2.6-pro";
      };

      providers.xprox = {
        name = "xprox";
        env = [ "XPROX_KEY" ];
        package = "aisdk:@ai-sdk/openai-compatible";
        settings = {
          baseURL = "http://openai-proxy.ddns.net:8080";
          apiKey = "{env:XPROX_KEY}";
        };
        models = {
          "mimo-v2.6-pro" = {
            name = "MiMo v2.6 Pro";
            capabilities = {
              tools = true;
              input = [
                "text"
                "image"
                "video"
                "audio"
              ];
              output = [ "text" ];
              reasoning = {
                supported = true;
                toggle = true;
                effort = [
                  "minimal"
                  "high"
                ];
              };
            };
            limit = {
              context = 1000000;
              output = 128000;
            };
          };

          "mimo-v2.6-flash" = {
            name = "MiMo v2.6 Flash";
            capabilities = {
              tools = true;
              input = [
                "text"
                "image"
                "video"
                "audio"
              ];
              output = [ "text" ];
              reasoning = {
                supported = true;
                toggle = true;
                effort = [
                  "minimal"
                  "high"
                ];
              };
            };
            limit = {
              context = 1000000;
              output = 128000;
            };
          };
        };
      };
    };
  };
}
