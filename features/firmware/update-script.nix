# firmware-update, a helper around fwupdmgr; sysup, which brings a host up to
# date: pulls this repository, rebuilds NixOS and Home Manager, then installs
# firmware updates. `sysup all` does it on every host at once, followed in
# painel. The flake inputs are updated by hand, through a PR (see the README).
# sysup is a script rather than an alias so it also runs over SSH
# (`ssh -t t14s sysup`), where zsh aliases don't load.
{
  config,
  lib,
  ...
}: let
  inherit (config) vars;
in {
  flake.modules.homeManager.firmware = {
    config,
    pkgs,
    ...
  }: let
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
    #
    # Where painel is (the laptops and the desktop), sysup runs as a painel
    # job, so painel shows its progress: the "==> " lines are its steps. With
    # hosts, or `all`, it starts one job per host in the background, each
    # in its own tmux session, and painel follows them all; enter on one
    # there watches it and takes its sudo password. `all` is this host and
    # every other one that's online and lets this one log in.
    sysup = pkgs.writeShellApplication {
      name = "sysup";
      runtimeInputs = [pkgs.git pkgs.jq pkgs.nh firmware-update];
      text = ''
        self=${lib.escapeShellArg config.host.name}
        hosts=(${lib.escapeShellArgs (lib.attrNames vars.hosts)})

        step() {
          printf '\n\033[1m==> %s\033[0m\n' "$1"
        }

        update() {
          cd ${vars.user.configDir}
          if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
            echo "sysup: ${vars.user.configDir} has uncommitted changes" >&2
            exit 1
          fi

          # A local branch has nothing to pull from. The repository is
          # public, so it's pulled over HTTPS with no key: no passphrase
          # prompt, on any host, run here or over SSH. The remote keeps its
          # SSH address for pushing; only this pull is rewritten.
          if git rev-parse --abbrev-ref '@{upstream}' > /dev/null 2>&1; then
            step pull
            git -c "url.https://github.com/.insteadOf=git@github.com:" pull --ff-only
          fi
          step nixos
          nh os switch .
          step home
          nh home switch .
          step firmware
          firmware-update -y --no-reboot-check
        }

        if [ $# -eq 0 ]; then
          # Followed in painel, unless it already is a painel job (started
          # by `sysup all`, say) or there's no terminal to answer sudo in.
          if [ -z "''${PAINEL_JOB:-}" ] && [ -t 0 ] && command -v painel > /dev/null; then
            exec painel job run "sysup-$self" -- sysup
          fi
          update
          exit
        fi

        case "$1" in
          -h | --help)
            echo "usage: sysup              update this host"
            echo "       sysup all          update every host at once, followed in painel"
            echo "       sysup <host>...    update those hosts at once, followed in painel"
            exit 0
            ;;
        esac

        if ! command -v painel > /dev/null; then
          echo "sysup: following several hosts needs painel, which $self doesn't have; run sysup on each" >&2
          exit 1
        fi

        targets=()
        if [ "$1" = all ]; then
          targets+=("$self")
          # Online peers, by MagicDNS name and by hostname.
          online=$(tailscale status --json 2> /dev/null |
            jq -r '.Peer // {} | .[] | select(.Online) | (.DNSName | split(".")[0]), .HostName') || online=""
          for h in "''${hosts[@]}"; do
            [ "$h" = "$self" ] && continue
            if ! grep -qixF "$h" <<< "$online"; then
              echo "sysup: skipping $h: offline"
              continue
            fi
            if ! err=$(ssh -o BatchMode=yes -o ConnectTimeout=5 "$h" true 2>&1); then
              echo "sysup: skipping $h: can't log in (''${err##*$'\n'})"
              continue
            fi
            targets+=("$h")
          done
        else
          targets=("$@")
        fi

        started=()
        for h in "''${targets[@]}"; do
          if [ "$h" = "$self" ]; then
            cmd=(sysup)
          else
            # -t for sudo's prompt.
            cmd=(ssh -t "$h" sysup)
          fi
          if painel job start "sysup-$h" -- "''${cmd[@]}"; then
            started+=("sysup-$h")
          fi
        done
        [ ''${#started[@]} -gt 0 ] || exit 1

        echo
        echo "running: ''${started[*]}"
        echo "follow them in painel: enter watches one and takes its sudo password, ctrl+b d comes back"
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
