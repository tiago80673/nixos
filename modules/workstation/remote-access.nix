# Remote access over Tailscale: SSH into piupiu from anywhere on the tailnet
# without exposing anything to the LAN/internet.
#
# First-time setup (once, interactively): `sudo tailscale up` and log in.
# Then in the admin console, disable key expiry for this machine so it
# doesn't drop off the tailnet while unattended.
{ lib, ... }:

let
  # Keep the laptop awake for unattended use (lid closed, no idle suspend).
  # Flip to false when back to normal laptop use.
  stayAwake = true;
in
{
  services.tailscale = {
    enable = true;
    # Tailscale SSH: authenticates with tailnet identity, so any of my tailnet
    # devices can `ssh tiagoc@piupiu` without managing keys.
    # --accept-dns=false: don't let MagicDNS take over /etc/resolv.conf, keep
    # the static 1.1.1.1 setup from configuration.nix. Clients still resolve
    # `piupiu` via their own MagicDNS.
    extraSetFlags = [
      "--ssh"
      "--accept-dns=false"
    ];
  };

  # Plain OpenSSH as a fallback, reachable only through the tailnet: the port
  # is not opened on the firewall, only tailscale0 is trusted.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PermitRootLogin = "no";
      AllowUsers = [ "tiagoc" ];
    };
  };
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # Never suspend/hibernate (also blocks GNOME's idle auto-suspend), and
  # ignore the lid so it can stay closed.
  systemd.targets = lib.mkIf stayAwake (
    lib.genAttrs [ "sleep" "suspend" "hibernate" "hybrid-sleep" ] (_: {
      enable = false;
    })
  );
  services.logind.settings.Login = lib.mkIf stayAwake {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };
}
