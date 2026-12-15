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

    # The servers (hosts without a desktop: the t14s and the pi) are logged
    # into from the other machines, so they accept each one's key. On the pi,
    # logging in with the key is also what hands it to the agent to forward
    # (AddKeysToAgent, in ssh-agent).
    users.users.${vars.user.name}.openssh.authorizedKeys.keys = lib.mkIf (!builtins.elem "desktop" vars.hosts.${host}.features) (
      lib.mapAttrsToList (_: h: h.sshKey)
      (lib.filterAttrs (name: h: name != host && h.sshKey != null) vars.hosts)
    );
  };
}
