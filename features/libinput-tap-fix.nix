# Temporary: libinput 1.33.1 instead of the 1.33.0 nixpkgs-weekly ships.
# 1.33.0 has a touchpad tap regression (libinput #1396, fixed by !1574 in
# 1.33.1): a touch that libinput marked as a palm and that goes back to
# hovering trips the assertion `tp->tap.nfingers_down <= tp->nfingers_down`,
# which aborts Hyprland, and Hyprland restarts in safe mode. It hit the t14's
# SynPS/2 touchpad twice. The bug is not specific to PS/2 touchpads, so the
# framework lists this feature too.
# Remove this feature once nixpkgs-weekly has libinput 1.33.1 or later; the
# assertion below fails the build when that happens.
# Home Manager is standalone and runs Hyprland from its own pkgs, so the
# overlay goes on both sides.
let
  nixpkgs.overlays = [
    (_final: prev: {
      libinput = assert prev.lib.assertMsg (prev.libinput.version == "1.33.0")
      "nixpkgs has libinput ${prev.libinput.version}: remove features/libinput-tap-fix.nix";
        prev.libinput.overrideAttrs (_: rec {
          version = "1.33.1";
          src = prev.fetchFromGitLab {
            domain = "gitlab.freedesktop.org";
            owner = "libinput";
            repo = "libinput";
            tag = version;
            hash = "sha256-LwAxnx+/nnWavsEXnmYxHkxHukm/wvupmS5enK2ShaA=";
          };
        });
    })
  ];
in {
  flake.modules.nixos.libinput-tap-fix = {inherit nixpkgs;};
  flake.modules.homeManager.libinput-tap-fix = {inherit nixpkgs;};
}
