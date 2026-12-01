# painel in the browser: Chrome's startup, home and new tab page is painel's
# start page, the same panels, prompt and keys as painel, from the same
# settings (features/painel/painel.nix).
#
# nix-painel writes the page and handles its launch: links: tools, scripts and
# projects open in kitty (painel's `terminal`), and only what painel's
# settings list runs. Here are only Chrome's policies, which point it at the
# page and let it open launch: links from file:// pages without asking; any
# other page asks.
{config, ...}: let
  inherit (config) vars;

  # programs.painel.startpage.dir's default.
  pageUrl = "file://${vars.user.home}/.local/share/painel/startpage/index.html";
in {
  # Chrome reads these policies from /etc/opt/chrome/policies/managed.
  flake.modules.nixos.painel.programs.chromium = {
    enable = true;
    extraOpts = {
      RestoreOnStartup = 4; # open the startup URLs
      RestoreOnStartupURLs = [pageUrl];
      HomepageLocation = pageUrl;
      HomepageIsNewTabPage = false;
      ShowHomeButton = true;
      NewTabPageLocation = pageUrl;
      AutoLaunchProtocolsFromOrigins = [
        {
          protocol = "launch";
          allowed_origins = ["file://*"];
        }
      ];
    };
  };

  flake.modules.homeManager.painel = {config, ...}: {
    programs.painel.startpage.enable = true;

    assertions = [
      {
        assertion = "file://${config.programs.painel.startpage.dir}/index.html" == pageUrl;
        message = "painel's start page moved: update pageUrl in features/painel/startpage.nix";
      }
    ];
  };
}
