# Login screen: greetd runs tuigreet, which starts the Hyprland session.
#
# It looks like painel: Gruvbox, quiet borders, the host's accent on the title,
# the date and battery up top and the keys at the bottom. The user is filled
# in, so the cursor starts at the password. F2 edits the command to start, F3
# picks a session (Hyprland, or a shell when Hyprland is broken), F12 shuts
# down or reboots.
{config, ...}: let
  inherit (config) vars;
  inherit (import ../../lib/colors.nix) mix palette;
  c = palette ../stylix/gruvbox-dark-hard.yaml;

  # The console's 16 colors. tuigreet runs on a TTY, which can't show
  # truecolor, so it names these slots and the console shows them exactly. The
  # bright slots repeat the normal ones, except bright black, which is painel's
  # muted, and bright red and magenta, which hold orange and brown
  # so every accent has a slot.
  slot = {
    base08 = 1;
    base0B = 2;
    base0A = 3;
    base0D = 4;
    base0E = 5;
    base0C = 6;
    white = 7;
    muted = 8;
    base09 = 9;
    base0F = 13;
    bright = 15;
  };
  consoleColors = [
    c.base00
    c.base08
    c.base0B
    c.base0A
    c.base0D
    c.base0E
    c.base0C
    c.base05
    (mix c.base03 c.base04 0.4)
    c.base09
    c.base0B
    c.base0A
    c.base0D
    c.base0F
    c.base0C
    c.base07
  ];
in {
  flake.modules.nixos.hyprland = {
    config,
    pkgs,
    ...
  }: let
    host = config.networking.hostName;
    color = name: toString slot.${name};
    accent = color vars.hosts.${host}.accent;

    # What F3 offers. Hyprland comes from Home Manager, so the system has no
    # session files for it; start-hyprland is found on the login PATH.
    sessions = pkgs.linkFarm "greeter-sessions" [
      {
        name = "hyprland.desktop";
        path = pkgs.writeText "hyprland.desktop" ''
          [Desktop Entry]
          Name=Hyprland
          Exec=start-hyprland
        '';
      }
      {
        name = "shell.desktop";
        path = pkgs.writeText "shell.desktop" ''
          [Desktop Entry]
          Name=shell
          Exec=zsh --login
        '';
      }
    ];

    settings = (pkgs.formats.toml {}).generate "tuigreet.toml" {
      session = {
        # Every login starts Hyprland unless F2 or F3 says otherwise. The
        # choice isn't remembered, so a rescue shell doesn't stick.
        command = "start-hyprland";
        sessions_dirs = ["${sessions}"];
      };
      display = {
        show_time = true;
        time_format = "%a %-d %b · %H:%M"; # painel's header
        show_title = true;
        custom_title = "${vars.user.name}@${host}";
        greeting = "NixOS ${config.system.nixos.release} · ${config.system.nixos.codeName}";
        align_greeting = "left";
        battery = true;
      };
      # Filled in and remembered, which skips straight to the password.
      remember = {
        default_user = vars.user.name;
        username = true;
      };
      secret = {
        mode = "characters";
        characters = "•";
      };
      layout = {
        width = 56;
        window_padding = 1;
        widgets = {
          time_position = "top";
          status_position = "bottom";
          battery_position = "right";
          status_bar.show_background = false;
        };
      };
      power = {
        shutdown = "systemctl poweroff";
        reboot = "systemctl reboot";
      };
      theme = {
        border = color "muted";
        text = color "white";
        time = color "muted";
        title = accent;
        greet = color "muted";
        prompt = color "base0D"; # painel's prompt sign
        input = color "bright";
        action = color "muted";
        button = accent;
      };
    };
  in {
    services.greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --config ${settings}";
          user = "greeter";
        };
      };
    };

    environment.systemPackages = with pkgs; [tuigreet];

    # Where tuigreet remembers the last user.
    systemd.tmpfiles.rules = ["d /var/cache/tuigreet 0755 greeter greeter -"];

    # The palette above, and Terminus at 16x32 so the TTY is readable on a
    # laptop screen. It has ›, · and •, but no ❯ or rounded corners.
    console = {
      colors = consoleColors;
      packages = [pkgs.terminus_font];
      font = "ter-v32n";
    };

    # https://www.reddit.com/r/NixOS/comments/u0cdpi/tuigreet_with_xmonad_how/
    systemd.services.greetd.serviceConfig = {
      Type = "idle";
      StandardInput = "tty";
      StandardOutput = "tty";
      StandardError = "journal"; # Avoid errors on screen

      # Avoid bootlogs on screen
      TTYReset = true;
      TTYVHangup = true;
      TTYVDisallocate = true;
    };

    # Prevent freeze at shutdown
    # systemd.extraConfig = "DefaultTimeoutStopSec=10s";
  };
}
