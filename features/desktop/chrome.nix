# Google Chrome's policies, which it reads from
# /etc/opt/chrome/policies/managed (the start page's are in
# features/painel/startpage.nix).
#
# Passwords live in Bitwarden, against the self-hosted Vaultwarden: its
# extension is always installed, and Chrome's own password manager is off so
# the two don't both offer to save. The extension's server URL is set once in
# the extension itself.
{
  flake.modules.nixos.desktop.programs.chromium = {
    enable = true;
    extensions = [
      "nngceckbapebfimnlniiiahkandclblb" # Bitwarden Password Manager
    ];
    extraOpts.PasswordManagerEnabled = false;
  };
}
