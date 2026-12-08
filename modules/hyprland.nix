{ lib, config, pkgs, hyprland, nixpkgs-unstable, walker, ... }:
with lib;
let
  # Shorter name to access final settings a 
  # user of hello.nix module HAS ACTUALLY SET.
  # cfg is a typical convention.
  cfg = config.custom.hyprland;

  swayidleScript = pkgs.writeShellScript "sleep.sh" "echo foo > /home/christopher/testexec.txt";

  # Turn all monitors back on, retrying until each one reports DPMS on.
  dpmsWake = pkgs.writeShellScript "hypr-dpms-wake" ''
    for _ in 1 2 3 4 5; do
      timeout 5 hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })' >/dev/null 2>&1
      sleep 2
      if timeout 5 hyprctl monitors -j \
        | ${pkgs.jq}/bin/jq -e 'length > 0 and all(.[]; .dpmsStatus)' >/dev/null; then
        exit 0
      fi
    done
    exit 1
  '';
in
{

  imports = [
    ./hyprpaper.nix
    ./media/playerctl.nix
    /* hyprland.nixosModules.default */
  ];

  # Declare what settings a user of this "hello.nix" module CAN SET.
  options.custom.hyprland = {
    enable = mkEnableOption "Enable hyprland, waybar, light, hyprpaper";
  };

  config = mkIf cfg.enable {
    # Add hyprland cachix 
    nix.settings = {
      substituters = [ "https://hyprland.cachix.org" ];
      trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
    };
    # Hyprland
    programs.hyprland = {
      enable = true;
      withUWSM = true;
      #package = nixpkgs-unstable.legacyPackages.${pkgs.system}.hyprland;
      #package = hyprland.packages.${pkgs.system}.hyprland;
    };

    # Light daemon support for backlight
    # TODO: find replacement 
    # The corresponding package was removed from nixpkgs due to being unmaintained upstream. `brightnessctl` and `hardware.acpilight` offer replacements.

    # programs.light.enable = false;

    # Enable Wayland Ozone for Electron apps
    environment.sessionVariables.NIXOS_OZONE_WL = "1";

    users.users.christopher = {
      # Add user to group for enabling brightness setting to user 
      extraGroups = [ "video" ];
      packages = with pkgs; [
        alacritty # Terminal emulator
        grimblast # Screenshot
      ];
    };

    # Enable playerctl
    custom.media.playerctl.enable = true;

    # Fonts for hyprland theme
    fonts.packages = with pkgs; ([
      font-awesome
    ] ++ (with nerd-fonts; [ fira-code agave hack droid-sans-mono ]));

    # Enable hyprpaper
    custom.hyprpaper.enable = true;

    # Set display targetwallpapers
    custom.hyprpaper.target = [ "DP-1" "DP-2" "HDMI-A-1" ];

    # Set wallpaper
    custom.hyprpaper.wallpaperFile = "${../assets/wallpapers/LatourdeCarol.jpg}";

    # Configure everything with homemanager
    home-manager.users.christopher = { ... }: {
      imports = [
        walker.homeManagerModules.default
      ];

      programs.walker = {
        enable = true;
        runAsService = true;
        package = pkgs.walker;
      };
      services.hypridle = {
        enable = true;

        settings = {
          general = {
            # A single DPMS enable does not reliably wake all monitors here
            # (multiple DRM devices), so retry until every monitor reports on.
            after_sleep_cmd = "${dpmsWake}";
            ignore_dbus_inhibit = false;
            lock_cmd = "${pkgs.hyprlock}/bin/hyprlock";
          };

          listener = [
            {
              timeout = 900;
              on-timeout = "${pkgs.hyprlock}/bin/hyprlock";
            }
          ];
        };

      };

      home.pointerCursor = {
        gtk.enable = true;
        # x11.enable = true;
        package = pkgs.phinger-cursors;
        name = "phinger-cursors-light";
        size = 32;
      };

      gtk = {
        enable = true;
        theme = {
          package = pkgs.flat-remix-gtk;
          name = "Flat-Remix-GTK-Grey-Darkest";
        };

        iconTheme = {
          package = pkgs.adwaita-icon-theme;
          name = "Adwaita";
        };

        font = {
          name = "Fira Sans";
          size = 11;
        };
      };

      # Notification daemon
      services.dunst.enable = true;

      programs.hyprlock = {
        enable = true;
        settings = {
          # inspiration from https://github.com/justinmdickey/publicdots/blob/main/.config/hypr/hyprlock.conf
          background = [
            {
              path = "screenshot";
              blur_passes = 3; # 0 disables blurring
              blur_size = 8;
              noise = 1.17e-2;
            }
          ];

          label = map
            (m:
              {
                monitor = m;
                text = "$TIME";
                color = "rgba(242, 243, 244, 0.75)";
                font_size = 95;
                font_family = "JetBrains Mono";
                position = "0, 300";
                halign = "center";
                valign = "center";
              }) [ "DP-2" "HDMI-A-1" ] ++ # Show time left/right monitors
          [{

            monitor = "DP-1";
            text = ''cmd[update:1000] echo $(date +"%A, %B %d")'';
            color = "rgba(242, 243, 244, 0.75)";
            font_size = 22;
            font_family = "JetBrains Mono";
            position = "0, 200";
            halign = "center";
            valign = "center";

          }]; # Password on center

          image = {
            path = "${../assets/profile/duck.jpg}";
            position = "0, 50";
            halign = "center";
            valign = "center";
          };

          input-field = {
            monitor = "DP-1";
            size = "200,50";
            outline_thickness = 2;
            dots_size = 0.2; # Scale of input-field height, 0.2 - 0.8
            dots_spacing = 0.35; # Scale of dots' absolute size, 0.0 - 1.0
            dots_center = true;
            outer_color = "rgba(0, 0, 0, 0)";
            inner_color = "rgba(0, 0, 0, 0.2)";
            font_color = "rgb(111, 45, 104)";
            fade_on_empty = false;
            rounding = -1;
            check_color = "rgb(30, 107, 204)";
            placeholder_text = ''<i><span foreground="##cdd6f4">Input Password...</span></i>'';
            hide_input = false;
            position = "0, -150";
            halign = "center";
            valign = "center";
          };
        };
      };

      # Use Hyprland from Unstable
      # wayland.windowManager.hyprland.package = nixpkgs-unstable.legacyPackages.${pkgs.system}.hyprland;

      wayland.windowManager.hyprland = {
        enable = true;
        # home.stateVersion < 26.05 still defaults to hyprlang, so opt in explicitly.
        configType = "lua";

        settings =
          let
            inherit (lib.generators) mkLuaInline;
            toLua = lib.generators.toLua { };

            # hl.bind(keys, dispatcher, options)
            bind = keys: dispatcher: options: { _args = [ keys dispatcher options ]; };

            dsp = {
              exec_cmd = cmd: mkLuaInline "hl.dsp.exec_cmd(${toLua cmd})";
              focus = arg: mkLuaInline "hl.dsp.focus(${toLua arg})";
              exit = mkLuaInline "hl.dsp.exit()";
              window = {
                move = arg: mkLuaInline "hl.dsp.window.move(${toLua arg})";
                float = arg: mkLuaInline "hl.dsp.window.float(${toLua arg})";
                fullscreen = mkLuaInline "hl.dsp.window.fullscreen()";
                pseudo = mkLuaInline "hl.dsp.window.pseudo()";
                close = mkLuaInline "hl.dsp.window.close()";
                drag = mkLuaInline "hl.dsp.window.drag()";
                resize = mkLuaInline "hl.dsp.window.resize()";
              };
              workspace = {
                toggle_special = name: mkLuaInline "hl.dsp.workspace.toggle_special(${toLua name})";
              };
            };

            mod = "SUPER";

            brightnessIncreaseStep = "5";
            brightnessDecreaseStep = "5";
            audioDecreasePercent = "5";
            audioIncreasePercent = "5";

            # See https://wiki.hypr.land/Configuring/Basics/Monitors/
            rotate = false;
            leftMostWidth = if rotate then 1080 else 1920;
            leftMostTransform = if rotate then 3 else 0;
          in
          {
            monitor = [
              {
                output = "HDMI-A-1";
                mode = "1920x1080";
                position = "0x0";
                scale = "1";
                transform = leftMostTransform;
              }
              {
                output = "DP-2";
                mode = "3840x2160";
                position = "${toString leftMostWidth}x0";
                scale = "1.5";
              }
              {
                output = "DP-1";
                mode = "3840x2160";
                position = "${toString (2560 + leftMostWidth)}x0";
                scale = "1.5";
              }
            ];

            env = map (e: { _args = e; }) [
              [ "AQ_DRM_DEVICES" "/dev/dri/card0:/dev/dri/card1" ]
              [ "HYPRCURSOR_THEME" "MyCursor" ]
              [ "HYPRCURSOR_SIZE" "32" ]
            ];

            # For all categories, see https://wiki.hypr.land/Configuring/Basics/Variables/
            config = {
              input = {
                kb_layout = "de";
                follow_mouse = 1;
                touchpad.natural_scroll = true;
                sensitivity = 0; # -1.0 - 1.0, 0 means no modification.
              };

              general = {
                gaps_in = 1;
                gaps_out = 1;
                border_size = 2;
                col = {
                  active_border = {
                    colors = [ "rgba(33ccffee)" "rgba(00ff99ee)" ];
                    angle = 45;
                  };
                  inactive_border = "rgba(595959aa)";
                };
                layout = "dwindle";
                resize_on_border = true;
              };

              animations.enabled = true;

              cursor.enable_hyprcursor = false;

              dwindle.preserve_split = true;

              master.new_status = "master";
            };

            curve = {
              _args = [
                "myBezier"
                {
                  type = "bezier";
                  points = [ [ 0.05 0.9 ] [ 0.1 1.05 ] ];
                }
              ];
            };

            animation = [
              { leaf = "windows"; enabled = true; speed = 7; bezier = "myBezier"; }
              { leaf = "windowsOut"; enabled = true; speed = 7; bezier = "default"; style = "popin 80%"; }
              { leaf = "border"; enabled = true; speed = 10; bezier = "default"; }
              { leaf = "fade"; enabled = true; speed = 7; bezier = "default"; }
              { leaf = "workspaces"; enabled = true; speed = 6; bezier = "default"; }
            ];

            bind = lib.flatten [
              (bind "${mod} + F" dsp.window.fullscreen { })
              (bind "${mod} + M" (dsp.exec_cmd "${pkgs.hyprlock}/bin/hyprlock") { })
              (bind "Print" (dsp.exec_cmd "grimblast copy area") { })

              # binds mod + [shift +] {1..9,0} to [move to] workspace {1..10}
              (builtins.genList
                (x:
                  let
                    ws = x + 1;
                    key = toString (lib.mod ws 10);
                  in
                  [
                    (bind "${mod} + ${key}" (dsp.focus { workspace = ws; }) { })
                    (bind "${mod} + SHIFT + ${key}" (dsp.window.move { workspace = ws; }) { })
                  ])
                10)

              (bind "${mod} + Q" (dsp.exec_cmd "alacritty") { })
              (bind "${mod} + SHIFT + Q" dsp.window.close { })
              (bind "${mod} + SHIFT + ALT + Q" dsp.exit { })
              (bind "${mod} + E" (dsp.exec_cmd "nautilus") { })
              (bind "${mod} + SPACE" (dsp.window.float { action = "toggle"; }) { })
              (bind "${mod} + D" (dsp.exec_cmd "${pkgs.walker}/bin/walker") { })
              (bind "${mod} + P" dsp.window.pseudo { }) # dwindle

              # Move focus with mod + hjkl
              (bind "${mod} + H" (dsp.focus { direction = "l"; }) { })
              (bind "${mod} + L" (dsp.focus { direction = "r"; }) { })
              (bind "${mod} + J" (dsp.focus { direction = "u"; }) { })
              (bind "${mod} + K" (dsp.focus { direction = "d"; }) { })

              # Scroll through existing workspaces with mod + scroll
              (bind "${mod} + mouse_down" (dsp.focus { workspace = "e+1"; }) { })
              (bind "${mod} + mouse_up" (dsp.focus { workspace = "e-1"; }) { })

              # Move/resize windows with mod + LMB/RMB and dragging
              (bind "${mod} + mouse:272" dsp.window.drag { mouse = true; })
              (bind "${mod} + mouse:273" dsp.window.resize { mouse = true; })

              # Brightness control
              (bind "XF86MonBrightnessDown" (dsp.exec_cmd "light -U ${brightnessDecreaseStep}") { })
              (bind "XF86MonBrightnessUp" (dsp.exec_cmd "light -A ${brightnessIncreaseStep}") { })

              # Scratchpad
              (bind "${mod} + SHIFT + T" (dsp.window.move { workspace = "special:T"; }) { })
              (bind "${mod} + T" (dsp.workspace.toggle_special "T") { })

              # Lower and raise volume with hold
              (bind "XF86AudioLowerVolume"
                (dsp.exec_cmd "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ ${audioDecreasePercent}%-")
                { repeating = true; })
              (bind "XF86AudioRaiseVolume"
                (dsp.exec_cmd "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ ${audioIncreasePercent}%+")
                { repeating = true; })

              # Previous/Play-Pause/Forward on AltGr+(F7/F8/F9)
              (bind "MOD5 + F7" (dsp.exec_cmd "playerctl previous") { repeating = true; })
              (bind "MOD5 + F8" (dsp.exec_cmd "playerctl play-pause") { repeating = true; })
              (bind "MOD5 + F9" (dsp.exec_cmd "playerctl next") { repeating = true; })

              # Mute default output on AltGr+F12
              (bind "MOD5 + F12" (dsp.exec_cmd "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") { repeating = true; })
            ];
          }
          // lib.optionalAttrs config.custom.hyprpaper.enable {
            # Execute apps at launch
            on = {
              _args = [
                "hyprland.start"
                (mkLuaInline ''
                  function()
                    hl.exec_cmd("hyprpaper-withconfig")
                  end'')
              ];
            };
          };
      };
      systemd.user.services.waybar.Unit.After = lib.mkForce "graphical-session.target";
      systemd.user.services.polkit-gnome-authentication-agent = {
        Unit = {
          Description = "Polkit GNOME authentication agent";
        };
        Install = {
          WantedBy = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
          Restart = "on-failure";
        };
      };
      programs.waybar = {
        enable = true;
        systemd.enable = true;
        style = ''
          * {
            /* `otf-font-awesome` is required to be installed for icons */
            border: #333333;
            border-radius: 10px;
            /* border-radius: 50%; */
            font-family: "Hack Nerd Font", FontAwesome, Roboto, Helvetica, Arial, sans-serif;
            font-size: 16px;
            /* background-color: #2B3031; */
            background-color: rgba(43, 48, 59, .0);
          }

          tooltip * {
            background-color: black;
          }

          window#waybar {
            /* border-bottom: 3px solid rgba(100, 114, 125, 0.5); */
            color: #FFFFFF;
            transition-property: background-color;
            transition-duration: .5s;
          }

          window#waybar.hidden {
            opacity: 0.2;
          }

          /*
          window#waybar.empty {
              background-color: transparent;
          }
          window#waybar.solo {
              background-color: #FFFFFF;
          }
          */

          window#waybar.termite {
            background-color: #3F3F3F;
          }

          window#waybar.firefox {
            background-color: #000000;
            border: none;
          }

          button {
            /* Use box-shadow instead of border so the text isn't offset */
            box-shadow: inset 0 -3px transparent;
            /* Avoid rounded borders under each button name */
            border: none;
            border-radius: 0;
          }

          /* https://github.com/Alexays/Waybar/wiki/FAQ#the-workspace-buttons-have-a-strange-hover-effect */
          button:hover {
            background: inherit;
          }

          #workspaces button {
            padding-left: 5px;
            padding-right: 5px;

            padding-top: 0;
            padding-bottom: 0;

            border-radius: 10px;

            background-color: transparent;
            color: #ffffff;

            margin-left: 1.5px;
            margin-right: 1.5px;
          }

          #workspaces button:hover {
            background-color: #333333;
          }

          #workspaces button.focused {
            background-color: #bbccdd;
          }

          #workspaces button.active {
            background-color: #bbccdd;
            color: #333333;
          }

          #workspaces button.urgent {
            background-color:#ffa000;
          }

          #window,
          #workspaces {
            margin: 0 4px;
          }

          #workspaces,
          #workspaces button,
          #workspaces button:hover,
          #workspaces button.focused,
          #workspaces button.urgent {
            /* padding-right: 0px;
              padding: 0px 6px;
              padding-left: 2px; */
          }

          #mode {
            background-color: #64727D;
            border-bottom: 3px solid #ffffff;
          }

          #clock,
          #battery,
          #cpu,
          #memory,
          #disk,
          #temperature,
          #backlight,
          #network,
          #pulseaudio,
          #wireplumber,
          #custom-media,
          #tray,
          #mode,
          #idle_inhibitor,
          #scratchpad,
          #custom-power,
          #mpd {
            padding: 0px 9px;
            padding-right: 13px;
            margin: 3px 3px;
            margin-bottom: 0px;
            color: #333333;
          }

          /* If workspaces is the leftmost module, omit left margin */
          .modules-left>widget:first-child>#workspaces {
            margin-left: 0;
          }

          /* If workspaces is the rightmost module, omit right margin */
          .modules-right>widget:last-child>#workspaces {
            margin-right: 0;
          }

          #clock {
            background-color: #bbccdd;
          }

          #battery {
            background-color: #bbccdd;
            color: #333333;
          }

          #battery.charging,
          #battery.plugged {
            color: #ffffff;
            background-color: #26A65B;
          }

          @keyframes blink {
            to {
              background-color: #ffffff;
              color: #000000;
            }
          }

          #battery.critical:not(.charging) {
            background-color: #f53c3c;
            color: #ffffff;
            animation-name: blink;
            animation-duration: 0.5s;
            animation-timing-function: linear;
            animation-iteration-count: infinite;
            animation-direction: alternate;
          }

          label:focus {
            background-color: #000000;
          }

          #cpu {
            background-color: #bbccdd;
            color: #000000;
          }

          #memory {
            background-color: #bbccdd;
          }

          #disk {
            background-color: #bbccdd;
          }

          #backlight {
            background-color: #bbccdd;
          }

          #network {
            background-color: #bbccdd;
          }

          #network.disconnected {
            background-color: #f53c3c;
          }

          #pulseaudio {
            background-color: #bbccdd;
          }

          #pulseaudio.muted {
            background-color: #bbccdd;
          }

          #wireplumber {
            background-color: #bbccdd;
          }

          #wireplumber.muted {
            background-color: #f53c3c;
          }

          #custom-media {
            background-color: #66cc99;
            color: #2a5c45;
            min-width: 100px;
          }

          #custom-media.custom-spotify {
            background-color: #66cc99;
          }

          #custom-media.custom-vlc {
            background-color: #ffa000;
          }

          #temperature {
            background-color: #bbccdd;
          }

          #temperature.critical {
            background-color: #eb4d4b;
          }

          #tray {
            background-color: #bbccdd;
          }

          #tray {
            background-color: #bbccdd;
          }

          #custom-power {
            background-color: #BBCCDD;
            padding-right: 13px;
          }

          #tray>.passive {
            -gtk-icon-effect: dim;
          }

          #tray>.needs-attention {
            -gtk-icon-effect: highlight;
            background-color: #eb4d4b;
          }

          #idle_inhibitor {
            background-color: #bbccdd;
          }

          #idle_inhibitor.activated {
            background-color: #ecf0f1;
            color: #2d3436;
          }

          #mpd {
            background-color: #bbccdd;
          }

          #mpd.disconnected {
            background-color: #f53c3c;
          }

          #mpd.stopped {
            background-color: #90b1b1;
          }

          #mpd.paused {
            background-color: #51a37a;
          }

          #language {
            background: #bbccdd;
            color: #333333;
            padding: 0 5px;
            margin: 0 5px;
            min-width: 16px;
          }

          #keyboard-state {
            background: #bbccdd;
            color: #333333;
            padding: 0 0px;
            margin: 0 5px;
            min-width: 16px;
          }

          #keyboard-state>label {
            padding: 0 5px;
          }

          #keyboard-state>label.locked {
            background: rgba(0, 0, 0, 0.2);
          }

          #scratchpad {
            background: rgba(0, 0, 0, 0.2);
          }

          #scratchpad.empty {
            background-color: transparent;
          }
        '';
        settings = [{
          layer = "top";
          position = "top";
          margin-left = 10;
          margin-right = 10;
          margin-top = 5;
          margin-bottom = 5;

          modules-left = [ "custom/power" "custom/media" "clock" "cpu" ];
          modules-center = [ "hyprland/workspaces" ];
          modules-right = [ "network" "backlight" "pulseaudio" "battery" "tray" ];


          "hyprland/workspaces" = {
            on-click = "activate";
            format = "{id}";
          };

          "hyprland/window" = {
            "format" = "{title}";
            "max-length" = 50;
            #"rewrite"={
            # "(.*) - Mozilla Firefox": "🌎 $1",
            # "(.*) - vim": " $1",
            # "(.*) - zsh": " [$1]"
            #    }
          };
          "keyboard-state" = {
            "numlock" = true;
            "capslock" = true;
            "format" = "{name} {icon}";
            "format-icons" = {
              "locked" = "";
              "unlocked" = "";
            };
          };

          "tray" = {
            # "icon-size"= 21;
            "spacing" = 10;
          };
          "clock" = {
            "tooltip-format" = "<big>{:%Y %B}</big>\n<tt><small>{calendar}</small></tt>";
            "format-alt" = "{:%Y-%m-%d}";
          };
          "temperature" = {
            # "thermal-zone"= 2;
            # "hwmon-path"= "/sys/class/hwmon/hwmon2/temp1_input";
            "critical-threshold" = 80;
            # "format-critical"= "{temperatureC}°C {icon}";
            "format" = "{temperatureC}°C {icon}";
            "format-icons" = [ "" "" "" ];
          };
          "cpu" = {
            "interval" = 5;
            "format" = "{usage}% ";
            "tooltip" = false;
          };
          "backlight" = {
            # "device"= "acpi_video1";
            "format" = "{percent}% {icon}";
            "format-icons" = [ "" "" "" "" "" "" "" "" "" ];
          };
          "battery" = {
            "states" = {
              # "good"= 95;
              "warning" = 30;
              "critical" = 15;
            };
            "format" = "{capacity}% {icon}";
            "format-charging" = "{capacity}% ";
            "format-plugged" = "{capacity}% ";
            "format-alt" = "{time} {icon}";
            # "format-good"= ""; # An empty format will hide the module
            # "format-full"= "";
            "format-icons" = [ "" "" "" "" "" ];
          };
          "battery#bat2" = {
            "bat" = "BAT2";
          };
          "network" = {
            # "interface"= "wlp2*"; # (Optional) To force the use of this interface
            "format-wifi" = ""; #({essid} {signalStrength}%) 
            "format-ethernet" = "{ipaddr}/{cidr} ";
            "tooltip-format-wifi" = "{essid} ({signalStrength}%) ";
            "tooltip-format" = "{ifname} via {gwaddr} ";
            "format-linked" = "{ifname} (No IP) ";
            "format-disconnected" = "Disconnected ⚠";
            "format-alt" = "{ifname}: {ipaddr}/{cidr}";
          };
          "pulseaudio" = {
            # "scroll-step"= 1; # %; can be a float
            "format" = "{volume}% {icon}"; #{format_source}";
            "format-bluetooth" = "{volume}% {icon} 󰂯"; #{format_source}";
            "format-bluetooth-muted" = "󰖁 {icon} 󰂯"; #{format_source}";
            "format-muted" = "󰖁 {format_source}";
            "format-source" = "{volume}% ";
            "format-source-muted" = "";
            "format-icons" = {
              "headphone" = "󰋋";
              "hands-free" = "󱡒";
              "headset" = "󰋎";
              "phone" = "";
              "portable" = "";
              "car" = "";
              "default" = [ "" "" "" ];
            };
            "on-click" = "${pkgs.pavucontrol}/bin/pavucontrol";
          };
          "custom/media" = {
            "format" = "{icon} {}";
            "return-type" = "json";
            "max-length" = 40;
            "format-icons" = {
              "spotify" = "";
              "default" = "🎜";
            };
            "escape" = true;
            "exec" = "$HOME/.config/waybar/mediaplayer.py 2> /dev/null"; # Script in resources folder
            # "exec"= "$HOME/.config/waybar/mediaplayer.py --player spotify 2> /dev/null" # Filter player based on name
          };
          "custom/power" = {
            "format" = "{icon}";
            "format-icons" = ""; # 󰣇
            "exec-on-event" = "true";
            "on-click" = "~/.config/hypr/scripts/sessionMenu.sh";
          };

        }];
      };
    };

    # Without this, hyprlock won't unlock
    security.pam.services.hyprlock = { };
  };
}
