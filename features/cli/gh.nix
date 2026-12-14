# GitHub CLI.
{config, ...}: let
  inherit (config) vars;
in {
  flake.modules.homeManager.cli = {
    config,
    lib,
    ...
  }: let
    sshKey = "${config.home.homeDirectory}/.ssh/id_ed25519";
    # A host reached with a forwarded agent (the pi) has no key of its own, and
    # each laptop forwards a different one, so git there offers whichever key
    # the agent holds instead of pinning one file.
    ownKey = !vars.hosts.${config.host.name}.forwardAgent;
  in {
    programs.gh = {
      enable = true;
      settings = {
        git_protocol = "ssh";
        editor = "nvim";
        aliases.co = "pr checkout";
      };
    };

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings."github.com" =
        {User = "git";}
        // lib.optionalAttrs ownKey {
          IdentityFile = sshKey;
          IdentitiesOnly = "yes";
        };
    };
  };
}
