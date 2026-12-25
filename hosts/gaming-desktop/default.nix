# Gaming desktop: AMD Ryzen 9 5900X, 64 GB, NVIDIA RTX 3080. The same desk
# setup as the laptops, on a machine that stays home.
{
  config,
  inputs,
  ...
}: let
  user = config.vars.user.name;
in {
  vars.hosts.gaming-desktop = {
    system = "x86_64-linux";
    features = with config.vars.featureSets; base ++ laptop;
    gpu = "nvidia";
    # green with a gamepad glyph, apart from the laptops and the servers.
    accent = "base0B";
    icon = "󰊴";
    sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILUltvYKXJ7BspHn+1j78I86pL8VQ15nmMCOQNzl+0qi";
    tailscaleIp = "100.82.194.29";
    # The Samsung LU28R55 over HDMI, 3840x2160 at scale 1.5. The lock screen
    # is laid out in logical pixels, so the size is the scaled one.
    display = {
      output = "HDMI-A-1";
      width = 2560;
      height = 1440;
    };

    nixos = {pkgs, ...}: {
      imports = [
        ./_hardware-configuration.nix
        inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
        inputs.nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
        inputs.nixos-hardware.nixosModules.common-pc
        inputs.nixos-hardware.nixosModules.common-pc-ssd
      ];

      # NVIDIA's own driver (the stable branch) with its open kernel modules,
      # which NVIDIA recommends from the RTX 20 series on. Power management
      # saves the video memory across suspend, so games and Hyprland don't
      # come back to a garbled or black screen.
      hardware.nvidia = {
        open = true;
        powerManagement.enable = true;
      };
      # Hardware video decoding through VA-API (browsers, mpv) on NVDEC.
      hardware.graphics.extraPackages = [pkgs.nvidia-vaapi-driver];
      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = "nvidia";
        NVD_BACKEND = "direct";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      };

      # The Steam library, on its own SSD. Not encrypted: it holds only games
      # that download again. A missing drive doesn't stop the boot. In Steam:
      # Settings > Storage > Add Drive > /mnt/games.
      fileSystems."/mnt/games" = {
        device = "/dev/disk/by-label/games";
        fsType = "ext4";
        options = ["nofail" "x-systemd.device-timeout=10s"];
      };
      systemd.tmpfiles.rules = ["d /mnt/games 0755 ${user} users -"];

      # The Windows backup on the HDD is NTFS.
      boot.supportedFilesystems = ["ntfs"];

      # A desktop stays home, away from captive portals, so the captive
      # browser isn't bound to an interface; it asks NetworkManager for
      # whichever DNS server it has.
      programs.captive-browser.bindInterface = false;

      # A desktop stays home, so the laptops log into it with their keys, as
      # they do into the servers (features/ssh.nix leaves desktops out). The
      # servers don't need to get in, so their keys aren't here.
      users.users.${user}.openssh.authorizedKeys.keys = [
        config.vars.hosts.t14.sshKey
        config.vars.hosts.framework.sshKey
      ];

      swapDevices = [
        {
          device = "/swapfile";
          size = 8 * 1024;
        }
      ];

      # The disk unlocks itself at boot with a key sealed in the TPM (the
      # Ryzen's fTPM), as on the t14s. The TPM releases the key only on this
      # machine with its Secure Boot state (PCR 7) unchanged; when it refuses,
      # the passphrase still works. The key is enrolled once by hand after the
      # install:
      #   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-label/cryptroot
      # and again, with --wipe-slot=tpm2 added, after a Secure Boot change.
      # A BIOS password with USB boot turned off keeps anyone from booting
      # other media to get at the unlocked disk.
      boot.initrd.luks.devices.cryptroot.crypttabExtraOpts = ["tpm2-device=auto"];
      # With the disk unlocked at boot, editing the kernel command line in the
      # boot menu (init=/bin/sh) would give anyone at the keyboard a root shell.
      boot.loader.systemd-boot.editor = false;
    };
  };
}
