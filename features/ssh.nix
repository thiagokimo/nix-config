# OpenSSH server.
{
  config,
  lib,
  ...
}: let
  inherit (config) vars;
in {
  flake.modules.nixos.ssh = {config, ...}: let
    host = config.networking.hostName;
  in {
    services.openssh = {
      enable = true;
    };

    # A host that gets the agent forwarded (the pi) is logged into from the
    # others, so it accepts each one's key. Logging in with the key is also
    # what hands it to the agent to forward (AddKeysToAgent, in ssh-agent).
    users.users.${vars.user.name}.openssh.authorizedKeys.keys = lib.mkIf vars.hosts.${host}.forwardAgent (
      lib.mapAttrsToList (_: h: h.sshKey)
      (lib.filterAttrs (name: h: name != host && h.sshKey != null) vars.hosts)
    );
  };
}
