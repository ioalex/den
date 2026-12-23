# mirror DP-1 onto the GL.iNet Comet Pro KVM output (HDMI-A-2) using wl-mirror
_: {
  den.aspects.atlas.provides.to-users.homeManager =
    { lib, pkgs, ... }:
    let
      # headless: turn DP-1 off in niri so the KVM (HDMI-A-2) becomes a
      # standalone 2560x1440 desktop and kvm-mirror stops mirroring; off turns it back
      headless = pkgs.writeShellApplication {
        name = "headless";
        runtimeInputs = [
          pkgs.niri
          pkgs.jq
        ];
        text = ''
          oled="DP-1"
          kvm="HDMI-A-2"

          usage() {
            cat <<'EOF'
          Usage: headless [on|off|toggle|status]

            on      turn the OLED off in niri; the KVM becomes a standalone desktop
            off     turn the OLED back on; mirroring to the KVM resumes
            toggle  switch between the two (default when no argument is given)
            status  print whether headless mode is on or off
          EOF
          }

          # present and enabled in niri
          enabled() {
            niri msg --json outputs 2>/dev/null \
              | jq -e --arg o "$1" 'has($o) and .[$o].logical != null' >/dev/null 2>&1
          }

          present() {
            niri msg --json outputs 2>/dev/null | jq -e --arg o "$1" 'has($o)' >/dev/null 2>&1
          }

          headless_on() {
            if ! enabled "$oled"; then
              echo "headless mode is already on"
              return 0
            fi
            if ! enabled "$kvm"; then
              echo "headless: refusing to turn $oled off because $kvm (KVM) is not connected and enabled" >&2
              return 1
            fi
            niri msg output "$oled" off
            echo "headless mode on: $oled off, $kvm is a standalone desktop"
          }

          headless_off() {
            if enabled "$oled"; then
              echo "headless mode is already off"
              return 0
            fi
            if ! present "$oled"; then
              echo "headless: $oled is not connected, nothing to turn on" >&2
              return 1
            fi
            niri msg output "$oled" on
            echo "headless mode off: $oled on"
          }

          case "''${1:-toggle}" in
            on) headless_on ;;
            off) headless_off ;;
            toggle)
              if enabled "$oled"; then headless_on; else headless_off; fi
              ;;
            status)
              if enabled "$oled"; then echo "headless mode off"; else echo "headless mode on"; fi
              ;;
            -h|--help|help) usage ;;
            *) usage >&2; exit 2 ;;
          esac
        '';
      };
      kvm-mirror = pkgs.writeShellApplication {
        name = "kvm-mirror";
        runtimeInputs = [
          pkgs.wl-mirror
          pkgs.niri
          pkgs.jq
          pkgs.coreutils
          pkgs.procps
        ];
        text = ''
          src="''${KVM_MIRROR_SOURCE:-DP-1}"
          dst="''${KVM_MIRROR_TARGET:-HDMI-A-2}"
          mirror_pid=""

          stop_mirror() {
            if [ -n "$mirror_pid" ]; then
              kill "$mirror_pid" 2>/dev/null || true
              wait "$mirror_pid" 2>/dev/null || true
              mirror_pid=""
            fi
          }

          trap 'exit 0' TERM INT
          trap stop_mirror EXIT

          # present and enabled in niri
          enabled() {
            niri msg --json outputs 2>/dev/null \
              | jq -e --arg o "$1" 'has($o) and .[$o].logical != null' >/dev/null 2>&1
          }

          running() {
            [ -n "$mirror_pid" ] || return 1
            local state
            state=$(ps -o stat= -p "$mirror_pid" 2>/dev/null) || return 1
            [[ $state != Z* ]]
          }

          while true; do
            if enabled "$src" && enabled "$dst"; then
              if ! running; then
                [ -n "$mirror_pid" ] && wait "$mirror_pid" 2>/dev/null
                wl-mirror --fullscreen-output "$dst" --scaling fit "$src" &
                mirror_pid=$!
              fi
            else
              stop_mirror
            fi
            # background + wait so TERM/INT are handled straight away
            sleep 2 &
            wait $! || true
          done
        '';
      };
    in
    {
      home.packages = [
        kvm-mirror
        headless
      ];

      systemd.user.services.kvm-mirror = {
        Unit = {
          Description = "Mirror DP-1 onto the Comet Pro KVM output (wl-mirror)";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
          # niri --session imports NIRI_SOCKET into the systemd user manager.
          ConditionEnvironment = "NIRI_SOCKET";
        };
        Service = {
          ExecStart = lib.getExe kvm-mirror;
          Restart = "on-failure";
          RestartSec = 3;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
