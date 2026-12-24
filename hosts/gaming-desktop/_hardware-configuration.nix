# Written by hand before the install, from the labels the install gives the
# disks, so the flake can install this machine directly. Compare it with
# `nixos-generate-config --show-hardware-config` on the machine and take the
# kernel modules from there if they differ.
#
#   Micron 2210 NVMe (1 TB):   BOOT (ESP, FAT32) + cryptroot (LUKS2) -> nixos (ext4)
#   Samsung 850 EVO (2 TB):    games (ext4), the Steam library
#   Seagate HDD (1 TB):        not listed; holds the Windows backup (NTFS) for now
{
  config,
  lib,
  modulesPath,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot = {
    initrd = {
      availableKernelModules = ["nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod"];
      luks.devices.cryptroot.device = "/dev/disk/by-label/cryptroot";
    };
    kernelModules = ["kvm-amd"];
  };

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  swapDevices = [];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
