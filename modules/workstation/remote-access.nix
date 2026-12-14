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
    # Exit node: lets tailnet devices (e.g. the phone) route all their
    # internet traffic through piupiu. "server" turns on IP forwarding.
    # Still needs approving once in the admin console (Edit route settings).
    useRoutingFeatures = "server";
    # Tailscale SSH: authenticates with tailnet identity, so any of my tailnet
    # devices can `ssh tiagoc@piupiu` without managing keys.
    # --accept-dns=true: MagicDNS, so this machine resolves tailnet names
    # itself (https://piupiu.<tailnet>.ts.net is where tibi lives). Tailscale's
    # resolver still forwards everything else to the 1.1.1.1 setup from
    # configuration.nix.
    extraSetFlags = [
      "--ssh"
      "--accept-dns=true"
      "--advertise-exit-node"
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

  # Keep long-running things (e.g. `claude --remote-control`) alive after the
  # SSH connection drops: run them in tmux, detach with Ctrl-b d.
  programs.tmux.enable = true;

  # Self-recovery when nobody is around to hold the power button:
  # reboot 10s after a kernel panic (default 0 = hang forever), and arm the
  # hardware watchdog (iTCO) so a hard freeze, or a reboot that gets stuck,
  # resets the machine.
  boot.kernel.sysctl."kernel.panic" = 10;
  systemd.settings.Manager = {
    RuntimeWatchdogSec = "30s";
    RebootWatchdogSec = "2min";
  };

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
