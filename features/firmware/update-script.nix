# firmware-update, a helper around fwupdmgr; sysup, which brings a host up to
# date: pulls this repository, rebuilds NixOS and Home Manager, then installs
# firmware updates. The flake inputs are updated by a scheduled workflow
# (.github/workflows/flake-update.yml), through a PR.
# sysup is a script rather than an alias so it also runs over SSH
# (`ssh -tA t14s sysup`), where zsh aliases don't load.
{config, ...}: let
  inherit (config) vars;
in {
  flake.modules.homeManager.firmware = {pkgs, ...}: let
    firmware-update = pkgs.writeShellScriptBin "firmware-update" ''
      function help() {
        echo "Firmware Update Helper"
        echo "Usage:"
        echo "  firmware-update [options]"
        echo ""
        echo "Options:"
        echo "  -c, --check       Check for available firmware updates without installing"
        echo "  -h, --help        Show this help message"
        echo "  -y, --assume-yes  Install updates without prompting for confirmation"
        echo ""
        echo "Any additional options will be passed directly to fwupdmgr."
        exit 0
      }

      if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        help
      fi

      if [[ "$1" == "-c" || "$1" == "--check" ]]; then
        echo "Refreshing firmware metadata..."
        ${pkgs.fwupd}/bin/fwupdmgr refresh || true
        echo ""
        echo "Checking for firmware updates..."
        if ${pkgs.fwupd}/bin/fwupdmgr get-updates; then
          exit 0
        else
          exit_code=$?
          if [ $exit_code -eq 2 ]; then
            echo "No firmware updates available."
            exit 0
          fi
          exit $exit_code
        fi
      fi

      echo "Refreshing firmware metadata..."
      ${pkgs.fwupd}/bin/fwupdmgr refresh || true

      echo ""
      echo "Checking for firmware updates..."
      if ${pkgs.fwupd}/bin/fwupdmgr get-updates; then
        echo ""
        echo "Updates available! Installing firmware updates..."
        ${pkgs.fwupd}/bin/fwupdmgr update "$@"
      else
        exit_code=$?
        if [ $exit_code -eq 2 ]; then
          echo "No firmware updates available."
          exit 0
        else
          echo "Error checking for firmware updates (exit code: $exit_code)."
          exit $exit_code
        fi
      fi
    '';

    # Brings this host up to the branch it's on, normally main, or a flake
    # update's PR branch to try it before merging (`gh pr checkout`).
    # --no-reboot-check: -y would otherwise accept fwupd's "restart now?" in the
    # middle of a session or a CI job; the firmware installs at the next reboot,
    # whenever that is.
    sysup = pkgs.writeShellApplication {
      name = "sysup";
      runtimeInputs = [pkgs.git pkgs.nh firmware-update];
      text = ''
        cd ${vars.user.configDir}
        if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
          echo "sysup: ${vars.user.configDir} has uncommitted changes" >&2
          exit 1
        fi

        # A local branch has nothing to pull from.
        if git rev-parse --abbrev-ref '@{upstream}' > /dev/null 2>&1; then
          git pull --ff-only
        fi
        nh os switch .
        nh home switch .
        firmware-update -y --no-reboot-check
      '';
    };

    fwupmgr = pkgs.writeShellScriptBin "fwupmgr" ''
      exec ${pkgs.fwupd}/bin/fwupdmgr "$@"
    '';
  in {
    home.packages = [
      pkgs.fwupd
      firmware-update
      fwupmgr
      sysup
    ];
  };
}
