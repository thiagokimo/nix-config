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

    # tailscale serve fails at once when tailscaled is still starting, as it
    # is when a switch restarts both together; tailscale wait blocks until its
    # backend is running.
    serve = pkgs.writeShellScript "vaultwarden-tailscale-serve" ''
      set -e
      ${tailscale} wait
      exec ${tailscale} serve --bg --yes --https=443 http://127.0.0.1:${toString port}
    '';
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
    # tailscale runs, not once it's done. It first waits for tailscaled to be
    # running, then tailscale serve waits for good when Serve isn't enabled on
    # the tailnet, so the two get 60 seconds; then it fails and tries again,
    # which also covers tailscaled not being logged in yet at boot. After 10 tries (about 15 minutes) it gives up, and failure-alerts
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
        ExecStart = "${pkgs.coreutils}/bin/timeout 60 ${serve}";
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

    # vwrestore-test: proves the backup is a working vault, every few months.
    # Backs up now, copies the backup host's latest/ into memory, starts a
    # throwaway Vaultwarden on it (the same package the server runs: both come
    # from this flake's nixpkgs) and logs in with the Bitwarden CLI: master
    # password, then the authenticator code. Checks the integrity of the
    # database, that every item and folder decrypts and every attachment
    # downloads and decrypts. Everything is deleted on exit, Ctrl-C included.
    #
    # It runs on https://localhost with a certificate made for the run: the
    # Bitwarden clients refuse plain HTTP, even on localhost. The CLI keeps its
    # state with the copy, so the real Bitwarden setup is never touched, and
    # login only goes ahead once the CLI points at the throwaway server.
    restorePort = 8223;
    staged = "/tmp/vwrestore-test.tgz";
    vwrestore-test = pkgs.writeShellApplication {
      name = "vwrestore-test";
      runtimeInputs = [
        vwbackup
        pkgs.bitwarden-cli
        pkgs.coreutils
        pkgs.curl
        pkgs.file
        pkgs.gnutar
        pkgs.gzip
        pkgs.jq
        pkgs.openssh
        pkgs.openssl
        pkgs.sqlite
        pkgs.vaultwarden
      ];
      text = ''
        umask 077
        dir=$(mktemp -d "''${XDG_RUNTIME_DIR:?}/vwrestore-test.XXXXXX")
        url=https://localhost:${toString restorePort}
        server_pid=
        export BITWARDENCLI_APPDATA_DIR=$dir/bw
        export NODE_EXTRA_CA_CERTS=$dir/tls/cert.pem

        cleanup() {
          bw logout >/dev/null 2>&1 || true
          if [ -n "$server_pid" ]; then
            kill "$server_pid" 2>/dev/null || true
            wait "$server_pid" 2>/dev/null || true
          fi
          rm -rf "$dir"
          echo "Deleted $dir."
        }
        trap cleanup EXIT

        if (exec 3<>/dev/tcp/127.0.0.1/${toString restorePort}) 2>/dev/null; then
          echo "Port ${toString restorePort} is taken; stop what runs there first." >&2
          exit 1
        fi

        echo "== Backing up now, so the copy matches the vault as it is"
        vwbackup

        echo "== Copying ${backup}'s latest/ into $dir"
        # The backup is root-only, so it's packed in ${backup}'s /tmp for the
        # moment it takes to copy it, readable only by this user.
        ssh -t ${backup} "sudo sh -c 'umask 077 && tar -C /var/backup/vaultwarden-${server}/latest -czf ${staged} . && chown \"\$SUDO_USER\" ${staged}'"
        mkdir "$dir/data"
        ssh ${backup} "cat ${staged} && rm ${staged}" | tar -xzf - -C "$dir/data"
        chmod 700 "$dir/data"

        db() { sqlite3 -readonly "file:$dir/data/db.sqlite3?mode=ro" "$@"; }
        integrity=$(db 'pragma integrity_check')
        items=$(db 'select count(*) from ciphers where deleted_at is null')
        folders=$(db 'select count(*) from folders')
        attachments=$(db 'select count(*) from attachments a join ciphers c on c.uuid = a.cipher_uuid where c.deleted_at is null')
        twofactor=$(db 'select count(*) from twofactor where enabled = 1')
        echo "Database: integrity $integrity; $items items, $folders folders, $attachments attachments, $twofactor two-step login method(s)"
        db 'select atype, count(*) from ciphers where deleted_at is null group by atype' |
          sed 's/^1|/  logins: /; s/^2|/  secure notes: /; s/^3|/  cards: /; s/^4|/  identities: /; s/^5|/  SSH keys: /'
        [ "$integrity" = ok ] || { echo "The database is damaged." >&2; exit 1; }

        echo "== Starting a throwaway Vaultwarden on $url"
        mkdir "$dir/tls"
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 \
          -subj /CN=localhost -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' \
          -keyout "$dir/tls/key.pem" -out "$dir/tls/cert.pem" 2>/dev/null
        env DATA_FOLDER="$dir/data" WEB_VAULT_ENABLED=false \
          ROCKET_ADDRESS=127.0.0.1 ROCKET_PORT=${toString restorePort} DOMAIN="$url" \
          ROCKET_TLS="{certs=\"$dir/tls/cert.pem\",key=\"$dir/tls/key.pem\"}" \
          SIGNUPS_ALLOWED=false INVITATIONS_ALLOWED=false DISABLE_ICON_DOWNLOAD=true \
          vaultwarden >"$dir/server.log" 2>&1 &
        server_pid=$!
        for _ in $(seq 60); do
          curl -sf --cacert "$dir/tls/cert.pem" "$url/alive" >/dev/null && break
          kill -0 "$server_pid" 2>/dev/null || break
          sleep 0.5
        done
        if ! curl -sf --cacert "$dir/tls/cert.pem" "$url/alive" >/dev/null; then
          echo "The server didn't start:" >&2
          tail -20 "$dir/server.log" >&2
          exit 1
        fi

        echo "== Logging in with the Bitwarden CLI"
        bw config server "$url" >/dev/null
        if [ "$(bw status | jq -r .serverUrl)" != "$url" ]; then
          echo "The CLI doesn't point at $url; not logging in." >&2
          exit 1
        fi
        echo "Email, master password, then the current authenticator code (not the recovery code: it turns two-step login off)."
        BW_SESSION=$(bw login --raw)
        export BW_SESSION
        bw sync >/dev/null

        # bw list items leaves archived items out; they're asked for apart.
        bw list items >"$dir/active.json"
        bw list items --archived >"$dir/archived.json"
        jq -s add "$dir/active.json" "$dir/archived.json" >"$dir/items.json"
        got_items=$(jq length "$dir/items.json")
        got_archived=$(jq length "$dir/archived.json")
        # The list ends with "No Folder", which isn't one: its id is empty
        # (null in older CLIs).
        got_folders=$(bw list folders | jq '[.[] | select(.id != null and .id != "")] | length')
        mkdir "$dir/att"
        jq -r '.[] | select(.attachments) | .id as $i | .attachments[] | "\($i) \(.id)"' "$dir/items.json" |
          while read -r item id; do
            bw get attachment "$id" --itemid "$item" --output "$dir/att/" </dev/null >/dev/null
          done
        got_attachments=$(find "$dir/att" -type f | wc -l)

        echo "== Result"
        failed=0
        check() {
          if [ "$2" = "$3" ]; then
            echo "  ok    $1: $3"
          else
            echo "  FAIL  $1: $3 decrypted, $2 in the database"
            failed=1
          fi
        }
        check items "$items" "$got_items"
        echo "        ($got_archived of them archived)"
        check folders "$folders" "$got_folders"
        check attachments "$attachments" "$got_attachments"
        if [ "$got_attachments" -gt 0 ]; then
          echo "  attachment types:"
          find "$dir/att" -type f -exec file -b {} + | sort | uniq -c | sed 's/^/    /'
        fi
        if [ "$twofactor" -gt 0 ]; then
          echo "  ok    two-step login is on in this copy, and the login needed the code"
        else
          echo "  note  no two-step login in this copy"
        fi
        if [ "$failed" = 0 ]; then
          echo "The restore works. Note it in the homelab docs (backups.md, history.md)."
        else
          echo "The restore is incomplete." >&2
          exit 1
        fi
      '';
    };
  in
    lib.mkIf (servers != {} && backups != {}) {
      home.packages = [vwbackup vwrestore-test];
      programs.painel.settings.scripts = lib.mkAfter [
        {
          name = "vwbackup";
          alias = "vb";
          desc = "back the vault up now";
          cmd = ["vwbackup"];
          pause = true;
        }
        {
          name = "vwrestore-test";
          alias = "vr";
          desc = "prove the vault backup restores";
          cmd = ["vwrestore-test"];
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
