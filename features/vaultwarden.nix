# Vaultwarden: the password manager, a server for the Bitwarden apps (Android,
# iOS, browsers, desktop, CLI). Reached over the tailnet only, at
#
#   https://<host>.<tailnet>, e.g. https://t14s.tailb67d41.ts.net
#
# which is the "Self-hosted" server URL to give each Bitwarden app. Vaultwarden
# listens on loopback; tailscale serve answers on port 443 of the tailnet
# address with a Let's Encrypt certificate for the MagicDNS name, which the
# apps need (they refuse plain HTTP). HTTPS certificates have to be turned on
# once in the Tailscale admin console (DNS > HTTPS Certificates). Every device
# needs Tailscale on to sync; the apps keep an encrypted copy of the vault, so
# passwords still fill in while the server is out of reach.
#
# Nobody can sign up: accounts are invited from the admin page, which is only
# on while /etc/vaultwarden.env holds a token (mode 600, root). To turn it on:
#   nix shell nixpkgs#vaultwarden -c vaultwarden hash
# asks for an admin password and prints a line ADMIN_TOKEN='$argon2id$...';
#   sudo install -m 600 /dev/null /etc/vaultwarden.env
#   sudoedit /etc/vaultwarden.env     # paste that line
#   sudo systemctl restart vaultwarden
# Then, at
# https://<host>.<tailnet>/admin, Users > Invite User for each email; with no
# mail server set up, an invited email can create its account straight from
# the web vault's "Create account". Delete the file and restart to turn the
# admin page off again.
#
# The vault (a SQLite database, attachments and keys in /var/lib/vaultwarden)
# is copied every night at 23:00 to /var/backup/vaultwarden. At 23:30 the host
# with the vaultwarden-backup feature (the pi) pulls that copy into a dated
# folder in /var/backup/vaultwarden-<host>, keeping the last 30 nights, so a
# dead disk doesn't take the vault and its backup with it. Now and then, keep
# an encrypted export from an app too (Settings > Vault > Export vault).
#
# The pull logs in over SSH as vaultwarden-backup, with a key that can only
# read the backup folder (rrsync -ro). The key lives on the pi, made once with
#   sudo install -d -m 700 /var/lib/vaultwarden-backup
#   sudo ssh-keygen -t ed25519 -N "" -C vaultwarden-backup@pi \
#     -f /var/lib/vaultwarden-backup/id_ed25519
# and its public half is backupKey below. The pull fails, and failure-alerts
# says so, when it can't connect or the copy is more than 36 hours old.
#
# Gatus, on the monitoring host, checks that it answers over the tailnet
# address, through tailscale serve, and alerts when it doesn't.
{
  config,
  lib,
  ...
}: let
  inherit (config) vars;
  port = 8222;
  url = name: "https://${name}.${vars.tailnet}";

  backupDir = "/var/backup/vaultwarden";
  # The pi's key for pulling the backup, see above.
  backupKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJth+6jOOCSv3R1ZchKdXtnUS0XdZdniYb0tDRSwhOq0 vaultwarden-backup@pi";
  # The SSH host key of each host running Vaultwarden, so the pull only talks
  # to the real one (ssh-keyscan -t ed25519 <tailscale IP>).
  hostKeys.t14s = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIeVuT0RXZNKO/Y7L8SAXdMMmm/mhwcU5Dg3YgSWVEv6";

  servers = lib.filterAttrs (_: host: builtins.elem "vaultwarden" host.features) vars.hosts;
in {
  flake.modules.nixos.vaultwarden = {
    config,
    pkgs,
    ...
  }: let
    tailscale = lib.getExe config.services.tailscale.package;
  in {
    services.vaultwarden = {
      enable = true;
      inherit backupDir;
      config = {
        DOMAIN = url config.networking.hostName;
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = port;
        SIGNUPS_ALLOWED = false;
        INVITATIONS_ALLOWED = true;
        # Only the server's own users exist; hints would show to anyone who
        # can reach the login page.
        SHOW_PASSWORD_HINT = false;
      };
    };

    # The backup copies rsa_key.pem as 0600, like the rest of the vault; the
    # group (vaultwarden-backup's) gets read access, for the pull.
    systemd.services.backup-vaultwarden.serviceConfig.ExecStartPost = "${pkgs.coreutils}/bin/chmod -R g+rX ${backupDir}";

    # Only for the pull: its key can read the backup folder, nothing else.
    users.users.vaultwarden-backup = {
      isSystemUser = true;
      group = config.users.users.vaultwarden.group;
      # sshd runs the forced command through the login shell.
      useDefaultShell = true;
      openssh.authorizedKeys.keys = [
        ''command="${pkgs.rrsync}/bin/rrsync -ro ${backupDir}",restrict ${backupKey}''
      ];
    };

    # The admin token, when there is one. The leading "-" lets the service
    # start without the file, with the admin page off.
    systemd.services.vaultwarden.serviceConfig.EnvironmentFile = ["-/etc/vaultwarden.env"];

    # HTTPS on the tailnet address. tailscale serve keeps its configuration in
    # tailscaled's state; this sets it again at every boot and removes it when
    # the feature goes.
    #
    # It never holds up a deploy: as Type=exec it counts as started once
    # tailscale runs, not once it's done. tailscale serve waits for good when
    # Serve isn't enabled on the tailnet, so it gets 60 seconds; then it fails
    # and tries again, which also covers tailscaled not being logged in yet at
    # boot. After 10 tries (about 15 minutes) it gives up, and failure-alerts
    # says so.
    systemd.services.vaultwarden-tailscale-serve = {
      description = "Serve Vaultwarden over HTTPS on the tailnet";
      after = ["tailscaled.service" "vaultwarden.service"];
      wants = ["tailscaled.service"];
      wantedBy = ["multi-user.target"];
      startLimitIntervalSec = 1200;
      startLimitBurst = 10;
      serviceConfig = {
        Type = "exec";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = 30;
        ExecStart = "${pkgs.coreutils}/bin/timeout 60 ${tailscale} serve --bg --yes --https=443 http://127.0.0.1:${toString port}";
        ExecStop = "${tailscale} serve --https=443 off";
      };
    };
  };

  # On the host that keeps the copy, the pi: pulls the backup every night into
  # a dated folder, hard-linking files that didn't change, and keeps 30.
  flake.modules.nixos.vaultwarden-backup = {pkgs, ...}: let
    name = lib.head (lib.attrNames servers);
    server = vars.hosts.${name};
    dest = "/var/backup/vaultwarden-${name}";
    keyFile = "/var/lib/vaultwarden-backup/id_ed25519";

    pull = pkgs.writeShellApplication {
      name = "pull-vaultwarden-backup";
      runtimeInputs = [pkgs.coreutils pkgs.findutils pkgs.openssh pkgs.rsync];
      text = ''
        umask 077
        mkdir -p ${dest}
        cd ${dest}
        today=$(date +%F)
        rm -rf "$today.partial"

        link=()
        if [ -d latest ]; then
          link=(--link-dest=../latest)
        fi
        # The source is ".", the backup folder itself: rrsync 3.5 refuses "./".
        rsync -a "''${link[@]}" \
          -e "ssh -i ${keyFile} -o BatchMode=yes -o IdentitiesOnly=yes" \
          vaultwarden-backup@${server.tailscaleIp}:. "$today.partial/"

        # A copy left over from before the backup stopped working isn't one.
        if [ -z "$(find "$today.partial/db.sqlite3" -mmin -2160 2>/dev/null)" ]; then
          rm -rf "$today.partial"
          echo "the vault backup on ${name} is missing or more than 36 hours old" >&2
          exit 1
        fi

        rm -rf "$today"
        mv "$today.partial" "$today"
        ln -sfn "$today" latest
        find . -maxdepth 1 -type d -name '????-??-??' | sort | head -n -30 | xargs -r rm -rf
      '';
    };
  in {
    assertions = [
      {
        assertion = lib.length (lib.attrNames servers) == 1;
        message = "vaultwarden-backup needs exactly one host with the vaultwarden feature, found: ${toString (lib.attrNames servers)}";
      }
      {
        assertion = servers != {} -> hostKeys ? ${name} && server ? tailscaleIp;
        message = "vaultwarden-backup needs ${name}'s tailscaleIp and its host key in features/vaultwarden.nix";
      }
    ];

    programs.ssh.knownHosts."vaultwarden-${name}" = {
      hostNames = [server.tailscaleIp];
      publicKey = hostKeys.${name};
    };

    systemd.services.vaultwarden-backup-pull = {
      description = "Copy ${name}'s Vaultwarden backup here";
      after = ["network-online.target" "tailscaled.service"];
      wants = ["network-online.target"];
      # Right after boot, Tailscale may not be up yet: try again a few times
      # before giving up, which is when failure-alerts tells.
      startLimitIntervalSec = 3600;
      startLimitBurst = 4;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe pull;
        Restart = "on-failure";
        RestartSec = "10min";
      };
    };
    systemd.timers.vaultwarden-backup-pull = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "23:30";
        Persistent = true;
      };
    };
  };

  # vwbackup, on the laptops: backs the vault up now instead of waiting for
  # the night. The Vaultwarden host copies it, and the vaultwarden-backup host
  # pulls that copy at once and lists it. Over SSH with the laptop's agent;
  # each host asks for the sudo password. painel lists it with the scripts.
  flake.modules.homeManager.painel = {pkgs, ...}: let
    backups = lib.filterAttrs (_: host: builtins.elem "vaultwarden-backup" host.features) vars.hosts;
    server = lib.head (lib.attrNames servers);
    backup = lib.head (lib.attrNames backups);

    vwbackup = pkgs.writeShellApplication {
      name = "vwbackup";
      runtimeInputs = [pkgs.openssh];
      text = ''
        echo "Copying the vault on ${server}..."
        ssh -t ${server} sudo systemctl start backup-vaultwarden
        echo "Pulling the copy to ${backup}..."
        ssh -t ${backup} 'sudo systemctl start vaultwarden-backup-pull && sudo ls -l /var/backup/vaultwarden-${server}/latest/'
      '';
    };
  in
    lib.mkIf (servers != {} && backups != {}) {
      home.packages = [vwbackup];
      programs.painel.settings.scripts = lib.mkAfter [
        {
          name = "vwbackup";
          alias = "vb";
          desc = "back the vault up now";
          cmd = ["vwbackup"];
          pause = true;
        }
      ];
    };

  # Gatus, on the monitoring host, checks every host that lists this feature,
  # through tailscale serve as the apps reach it.
  flake.modules.nixos.monitoring = {
    services.gatus.settings.endpoints =
      lib.mapAttrsToList (name: _: {
        name = "vaultwarden";
        group = name;
        url = "${url name}/alive";
        interval = "1m";
        conditions = ["[STATUS] == 200"];
        alerts = [{type = "ntfy";}];
      })
      (lib.filterAttrs (_: host: builtins.elem "vaultwarden" host.features) vars.hosts);
  };
}
