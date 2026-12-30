# Lenovo ThinkPad T14 Gen 2 (Intel).
{
  config,
  inputs,
  ...
}: {
  vars.hosts.t14 = {
    system = "x86_64-linux";
    # github-runners here are a standby for t14s: they only run while t14s is
    # down, see features/github-runners.nix.
    features = with config.vars.featureSets; base ++ laptop ++ ["github-runners" "libinput-tap-fix"];
    accent = "base0C";
    sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA0j4kKcvMRRP3WPPIQc4GCeQEgE6zBEzD/JNewDdFkj";
    tailscaleIp = "100.67.195.85";
    display = {
      output = "eDP-1";
      width = 1920;
      height = 1080;
    };

    nixos = {pkgs, ...}: let
      # Fix for Lenovo ThinkPad T14 Gen 2 (Intel) ACPI firmware bug:
      # SEN4._TMP (thermal sensor 4) calls the missing method _SB.PC00.RP09.PEGP.DDNT,
      # causing ACPI BIOS Error (AE_NOT_FOUND) and disabling thermal_zone6.
      acpiOverride =
        pkgs.runCommand "acpi-ddnt-fix" {
          nativeBuildInputs = [pkgs.acpica-tools pkgs.cpio];
        } ''
          cat << 'EOF' > ssdt-ddnt.dsl
          DefinitionBlock ("", "SSDT", 2, "LENOVO", "DDNTFIX", 0x00000001)
          {
              External (_SB.PC00.RP09.PEGP, DeviceObj)

              Scope (_SB.PC00.RP09.PEGP)
              {
                  Method (DDNT, 1, NotSerialized)
                  {
                      Return (Zero)
                  }
              }
          }
          EOF

          mkdir -p kernel/firmware/acpi
          iasl -p kernel/firmware/acpi/ssdt-ddnt.aml ssdt-ddnt.dsl
          find kernel | cpio -H newc -o > $out
        '';
    in {
      imports = [
        ./_hardware-configuration.nix
        inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t14
      ];

      boot.initrd.prepend = ["${acpiOverride}"];

      programs.captive-browser.interface = "wlp0s20f3";

      # Mesa hides the Tiger Lake GPU's Vulkan video decoding unless asked for
      # it, and GeForce NOW decodes its stream through Vulkan.
      services.flatpak.overrides.settings."com.nvidia.geforcenow".Environment.ANV_DEBUG = "video-decode";

      swapDevices = [
        {
          device = "/swapfile";
          size = 8 * 1024;
        }
      ];
    };
  };
}
