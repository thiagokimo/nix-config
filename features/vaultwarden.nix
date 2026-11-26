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
# is copied every night at 23:00 to /var/backup/vaultwarden. That copy is on
# the same disk: keep one elsewhere too, and now and then an encrypted export
# from an app (Settings > Vault > Export vault).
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
in {
  flake.modules.nixos.vaultwarden = {config, ...}: let
    tailscale = lib.getExe config.services.tailscale.package;
  in {
    services.vaultwarden = {
      enable = true;
      backupDir = "/var/backup/vaultwarden";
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

    # The admin token, when there is one. The leading "-" lets the service
    # start without the file, with the admin page off.
    systemd.services.vaultwarden.serviceConfig.EnvironmentFile = ["-/etc/vaultwarden.env"];

    # HTTPS on the tailnet address. tailscale serve keeps its configuration in
    # tailscaled's state; this sets it again at every boot and removes it when
    # the feature goes. It retries until tailscaled is up and logged in.
    systemd.services.vaultwarden-tailscale-serve = {
      description = "Serve Vaultwarden over HTTPS on the tailnet";
      after = ["tailscaled.service" "vaultwarden.service"];
      wants = ["tailscaled.service"];
      wantedBy = ["multi-user.target"];
      startLimitIntervalSec = 0;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = 15;
        ExecStart = "${tailscale} serve --bg --yes --https=443 http://127.0.0.1:${toString port}";
        ExecStop = "${tailscale} serve --https=443 off";
      };
    };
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
