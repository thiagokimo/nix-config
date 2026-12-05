# Tailscale mesh VPN.
{
  flake.modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;

      # Tailscale's own netfilter rules drop anything from 100.64.0.0/10 that
      # doesn't come in on tailscale0. Hotels and other guest Wi-Fi often hand
      # out addresses from that same CGNAT range, so their gateway and captive
      # portal answer from it and every reply is dropped: the portal never
      # loads. nodivert keeps Tailscale's chains but never jumps to them; the
      # NixOS firewall below already trusts tailscale0 by interface, and no
      # host is a subnet router or exit node, which is what the rest of those
      # chains are for.
      extraSetFlags = ["--netfilter-mode=nodivert"];
    };

    networking.firewall = {
      # Allow traffic across the Tailscale interface
      trustedInterfaces = ["tailscale0"];

      # Required if using Tailscale exit nodes or subnet routing
      checkReversePath = "loose";
    };
  };
}
