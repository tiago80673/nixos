{ pkgs, ... }:
let
  # Seconds per full rainbow cycle when no speed is given (rivalcfg's default is 1).
  defaultCycle = 15;

  mouse-lights = pkgs.writeShellApplication {
    name = "mouse-lights";
    runtimeInputs = [ pkgs.rivalcfg ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/mouse-lights"

      set_lights() {
        rivalcfg --logo-color "$1" --wheel-color "$1"
      }

      case "''${1:-toggle}" in
        on)
          ms=$(( ''${2:-${toString defaultCycle}} * 1000 ))
          set_lights "rgbgradient(duration=$ms; colors=0%: #ff0000, 33%: #00ff00, 66%: #0000ff)"
          echo on > "$state" ;;
        off) set_lights black; echo off > "$state" ;;
        toggle)
          if [ "$(cat "$state" 2>/dev/null)" = off ]; then exec "$0" on; else exec "$0" off; fi ;;
        *) echo "usage: mouse-lights [on [seconds]|off|toggle]" >&2; exit 1 ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [ mouse-lights ];

  # Let the logged-in user talk to SteelSeries mice without sudo. rivalcfg's
  # own rules grant access via the `input` group instead, which would also
  # expose every keyboard's raw events. The uaccess tag has to be set before
  # 73-seat-late.rules applies the ACLs, so this can't live in extraRules
  # (which lands in 99-local.rules). Both nodes are needed: nixpkgs' hidapi
  # uses the libusb backend, which opens /dev/bus/usb rather than hidraw.
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-mouse-lights.rules" ''
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1038", TAG+="uaccess"
      SUBSYSTEM=="usb", ATTRS{idVendor}=="1038", TAG+="uaccess"
    '')
  ];
}
