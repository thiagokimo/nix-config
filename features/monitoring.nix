# Uptime monitoring: Gatus checks every other host over Tailscale and posts to
# ntfy, which pushes the alerts to the phone. Both run on the host that lists
# this feature, and both are reached over the tailnet only: tailscale0 is a
# trusted interface, and no port is opened on any other.
#
#   Dashboard:     http://<host>:8080, or http://status.lan with the proxy
#   Notifications: subscribe to the `homelab` topic on http://<host>:2586 (or
#                  http://ntfy.lan) in the ntfy app, with Tailscale on.
#
# Servers (hosts without the desktop feature) alert when they go down and when
# they come back. Laptops come and go, so they only show on the dashboard.
#
# Service features add their own checks to this module, one per host that lists
# them (see features/jellyfin.nix): over loopback for the monitoring host's own
# services, at the Tailscale address for the others' (lib/monitoring.nix).
{
  config,
  lib,
  ...
}: let
  inherit (config) vars;

  gatusPort = 8080;
  ntfyPort = 2586;
  topic = "homelab";
in {
  flake.modules.nixos.monitoring = {config, ...}: let
    self = config.networking.hostName;
    address = vars.hosts.${self}.tailscaleIp or self;

    others = lib.filterAttrs (name: host: name != self && host.tailscaleIp != null) vars.hosts;
    isServer = host: !(builtins.elem "desktop" host.features);

    hostEndpoints = name: host: let
      alerts = lib.optional (isServer host) {type = "ntfy";};
    in [
      {
        name = "${name} ping";
        group = name;
        url = "icmp://${host.tailscaleIp}";
        interval = "1m";
        conditions = ["[CONNECTED] == true"];
        inherit alerts;
      }
      {
        name = "${name} ssh";
        group = name;
        url = "tcp://${host.tailscaleIp}:22";
        interval = "1m";
        conditions = ["[CONNECTED] == true"];
        inherit alerts;
      }
    ];
  in {
    services.gatus = {
      enable = true;
      settings = {
        web.port = gatusPort;
        ui.title = "Home lab";
        # History survives restarts.
        storage = {
          type = "sqlite";
          path = "/var/lib/gatus/data.db";
        };

        alerting.ntfy = {
          url = "http://127.0.0.1:${toString ntfyPort}";
          inherit topic;
          priority = 4;
          # Three failed checks in a row (about 3 minutes) before an alert, two
          # good ones before the all-clear.
          default-alert = {
            failure-threshold = 3;
            success-threshold = 2;
            send-on-resolved = true;
          };
        };

        endpoints =
          lib.concatLists (lib.mapAttrsToList hostEndpoints others)
          ++ [
            # The monitoring host itself. These can't alert: if they fail,
            # the alert has no way out.
            {
              name = "ntfy";
              group = self;
              url = "http://127.0.0.1:${toString ntfyPort}/v1/health";
              interval = "1m";
              conditions = ["[STATUS] == 200" "[BODY].healthy == true"];
            }
            {
              name = "internet";
              group = self;
              url = "https://github.com";
              interval = "5m";
              conditions = ["[STATUS] == 200"];
            }
          ];
      };
    };

    services.ntfy-sh = {
      enable = true;
      settings = {
        base-url = "http://${address}:${toString ntfyPort}";
        # All interfaces, so the phone reaches it over the tailnet; the
        # firewall keeps it off the home network.
        listen-http = ":${toString ntfyPort}";
        # With the proxy feature, requests through it carry the client's address
        # in X-Forwarded-For; without this, they'd all share one rate limit.
        # Without the proxy, the header isn't trusted.
        behind-proxy = config.services.caddy.enable;
      };
    };

    # Friendly names, with the proxy feature on the same host.
    services.caddy.virtualHosts = lib.mkIf config.services.caddy.enable {
      "http://status.${vars.lanDomain}".extraConfig = "reverse_proxy 127.0.0.1:${toString gatusPort}";
      "http://ntfy.${vars.lanDomain}".extraConfig = "reverse_proxy 127.0.0.1:${toString ntfyPort}";
    };
  };

  # Failed services: when any system service on a host that lists this feature
  # ends up failed, its name and last log lines go to the same ntfy topic. A
  # top-level drop-in gives every service OnFailure=notify-failure@<name>, and
  # the notifier resets it for itself, so a notifier that fails can't call
  # itself again. Services that restart on failure only count once they give up.
  #
  # The message goes straight to the monitoring host's Tailscale address, so a
  # DNS outage doesn't silence it.
  #
  # Every other server (t14s) watches the monitoring host in turn, since its
  # alerts can't report its own outage: it runs a second ntfy, tailnet only,
  # and checks the monitoring host's ntfy every minute. After three misses in a
  # row it posts to its own ntfy, and again once it answers. Subscribe to the
  # same topic on http://<that host>:2586 in the ntfy app as well. Its failure
  # alerts fall back to that ntfy too, when the monitoring host's doesn't take
  # them, so a service failing while the monitoring host is down still gets
  # through.
  flake.modules.nixos.failure-alerts = {
    config,
    pkgs,
    ...
  }: let
    self = config.networking.hostName;
    servers = lib.filterAttrs (_: host: builtins.elem "monitoring" host.features) vars.hosts;
    server = lib.head (lib.attrNames servers);
    address =
      if server == self
      then "127.0.0.1"
      else vars.hosts.${server}.tailscaleIp;
    watches = server != self && !(builtins.elem "desktop" vars.hosts.${self}.features);

    watch = pkgs.writeShellApplication {
      name = "watch-monitoring-host";
      runtimeInputs = [pkgs.bash pkgs.coreutils pkgs.curl pkgs.gnugrep];
      text = ''
        cd "$STATE_DIRECTORY"
        post() {
          curl --fail --silent --show-error --max-time 15 --retry 3 \
            --header "Title: $1" --header "Priority: $2" --header "Tags: $3" \
            --data-binary "$4" "http://127.0.0.1:${toString ntfyPort}/${topic}"
        }

        if curl --fail --silent --max-time 10 "http://${address}:${toString ntfyPort}/v1/health" | grep -q '"healthy":true'; then
          if [ -e down ]; then
            post "${server} is back" 3 white_check_mark \
              "ntfy on ${server} answers again, and its alerts with it."
            rm down
          fi
          rm -f misses
          exit 0
        fi

        misses=$(( $(cat misses 2>/dev/null || echo 0) + 1 ))
        echo "$misses" > misses
        echo "ntfy on ${server} didn't answer ($misses in a row)"
        if [ "$misses" -eq 3 ]; then
          if timeout 5 bash -c 'echo > /dev/tcp/${address}/22' 2> /dev/null; then
            why="${server} answers on SSH, but its ntfy doesn't, so its alerts can't get out."
          else
            why="${server} doesn't answer over Tailscale: it's off, hung or offline, and nothing else alerts while it's down."
          fi
          post "${server} is down" 5 rotating_light "$why"
          touch down
        fi
      '';
    };

    notify = pkgs.writeShellApplication {
      name = "notify-failure";
      runtimeInputs = [pkgs.coreutils pkgs.curl pkgs.systemd];
      text =
        ''
          unit="$1"
          # systemd 262's coredump units: systemd-coredumpd skips itself where
          # its requirements aren't met, and then systemd-coredump-register,
          # bound to it, fails at every boot and switch. Nothing to act on.
          # They're skipped here: a drop-in can't take OnFailure= away again.
          case "$unit" in
            systemd-coredumpd | systemd-coredump-register) exit 0 ;;
          esac
          # In early boot the log may not be readable yet; the alert still goes.
          logs=$(journalctl --unit "$unit" --lines 15 --no-pager --output cat 2>&1 | cut -c 1-200) || logs=""
          send() {
            curl --fail --silent --show-error --connect-timeout 5 --max-time 15 \
              --header "Title: $unit failed on ${self}" \
              --header "Priority: 4" \
              --header "Tags: warning" \
              --data-binary "$2" \
              "$1/${topic}"
          }
        ''
        + (
          if watches
          then ''
              body="''${logs:-(no log lines)}"
              deliver() {
                send "http://${address}:${toString ntfyPort}" "$body" && return
                echo "ntfy on ${server} didn't take it; posting to this host's own ntfy" >&2
                send "http://127.0.0.1:${toString ntfyPort}" "$body

            (Sent by ${self}'s own ntfy: ntfy on ${server} didn't answer.)"
              }
          ''
          else ''
            deliver() {
              send "http://${address}:${toString ntfyPort}" "''${logs:-(no log lines)}"
            }
          ''
        )
        # A unit that fails in early boot calls this before the network or
        # ntfy are up, so it tries again every 10 seconds for about three
        # minutes, each time with the fallback too, instead of giving up.
        + ''
          for _ in $(seq 18); do
            deliver && exit 0
            sleep 10
          done
          echo "no ntfy took the alert in three minutes" >&2
          exit 1
        '';
    };

    dropIns = pkgs.symlinkJoin {
      name = "notify-failure-drop-ins";
      paths = [
        (pkgs.writeTextDir "lib/systemd/system/service.d/10-notify-failure.conf" ''
          [Unit]
          OnFailure=notify-failure@%N.service
        '')
        # Sorts after 10-notify-failure.conf, so the reset wins.
        (pkgs.writeTextDir "lib/systemd/system/notify-failure@.service.d/99-no-recursion.conf" ''
          [Unit]
          OnFailure=
        '')
      ];
    };
  in {
    assertions = [
      {
        assertion = lib.length (lib.attrNames servers) == 1;
        message = "failure-alerts needs exactly one host with the monitoring feature, found: ${toString (lib.attrNames servers)}";
      }
    ];

    systemd.packages = [dropIns];

    # The second ntfy, as on the monitoring host: all interfaces, and the
    # firewall keeps it to the tailnet.
    services.ntfy-sh = lib.mkIf watches {
      enable = true;
      settings = {
        base-url = "http://${vars.hosts.${self}.tailscaleIp}:${toString ntfyPort}";
        listen-http = ":${toString ntfyPort}";
      };
    };

    systemd.services.watch-monitoring-host = lib.mkIf watches {
      description = "Check that ${server} and its ntfy are up";
      after = ["ntfy-sh.service" "tailscaled.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe watch;
        DynamicUser = true;
        # Counts the misses across runs.
        StateDirectory = "watch-monitoring-host";
      };
    };
    systemd.timers.watch-monitoring-host = lib.mkIf watches {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "2min";
        OnUnitActiveSec = "1min";
      };
    };

    systemd.services."notify-failure@" = {
      description = "Push the failure of %i to ntfy";
      # Without the default dependencies, which would make it require
      # sysinit.target: a unit that fails during early boot, before
      # sysinit.target, would then start sysinit.target again, and with it
      # the units it wants. systemd 262's systemd-coredumpd skips itself
      # there and its register unit fails, so the boot looped on those two
      # and never got further (t14s, 2026-12-29). Ordered and stopped like
      # the units that do have them, at shutdown.
      unitConfig.DefaultDependencies = false;
      # Only ordered after the local file systems, which pulls nothing in.
      after = ["local-fs.target"];
      conflicts = ["shutdown.target"];
      before = ["shutdown.target"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe notify} %i";
        DynamicUser = true;
        # Reads the failed unit's log.
        SupplementaryGroups = ["systemd-journal"];
      };
    };
  };
}
