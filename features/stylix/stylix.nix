# Gruvbox Dark Hard everywhere through Stylix: colors, fonts, cursor and wallpaper.
{inputs, ...}: {
  flake.modules.homeManager.stylix = {
    config,
    lib,
    pkgs,
    ...
  }: {
    imports = [
      inputs.stylix.homeModules.stylix
    ];
    # Reminds to drop the enableReleaseChecks override below once Stylix
    # catches up with nixpkgs.
    warnings = lib.optional (config.stylix.release == lib.trivial.release) ''
      Stylix now reports release ${config.stylix.release}, matching nixpkgs.
      Remove `stylix.enableReleaseChecks = false` from features/stylix/stylix.nix.
    '';
    stylix = {
      enable = true;
      # Stylix master lags behind the weekly nixpkgs release; the warning above
      # fires when it catches up.
      enableReleaseChecks = false;
      base16Scheme = ./gruvbox-dark-hard.yaml;
      image = inputs.nix-wallpapers + "/gruvbox/7.jpg";
      polarity = "dark";
      cursor = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Ice";
        size = 24;
      };

      fonts = {
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        sansSerif = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        serif = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        emoji = {
          package = pkgs.noto-fonts-color-emoji;
          name = "Noto Color Emoji";
        };
        sizes = {
          applications = 16;
          desktop = 16;
          popups = 16;
          terminal = 16;
        };
      };
    };
  };
}
