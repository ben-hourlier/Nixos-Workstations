{ config, lib, pkgs, ... }:

{
  # ====================================================================
  # --- Security & Authentication ---
  # ====================================================================

  # Configures the graphical authentication agent for Polkit.
  # This is required for GUI applications to prompt for a password when elevated privileges 
  # are needed (e.g., modifying system partitions or changing system-wide settings).
  # Note: The system-level 'security.polkit.enable = true' must remain in 'configuration.nix'.
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    Unit = {
      Description = "polkit-gnome-authentication-agent-1";
      After = [ "graphical-session.target" ];
      # Stops with the session. "Wants" made each restart after a logout pull the
      # session target back up, before the new compositor existed.
      PartOf = [ "graphical-session.target" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
        Type = "simple";
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
    };
  };


  # ====================================================================
  # --- Other Background Services ---
  # ====================================================================

  # Enables the playerctld daemon.
  # This provides an MPRIS interface, allowing media players (like Spotify or Firefox) 
  # to be controlled globally via standard media keys or custom keyboard shortcuts.
  services.playerctld.enable = true;
  services.cliphist.enable = true;
  services.whisper-dictate.enable = true;

  # When the compositor restarts, wl-paste loses its connection and systemd restarts it
  # before the new Wayland socket exists. With no delay, the restarts hit the start limit
  # and systemd gives up, so the clipboard history silently stops recording.
  # Wait between restarts and never give up.
  systemd.user.services.cliphist.Unit.StartLimitIntervalSec = 0;
  systemd.user.services.cliphist.Service.RestartSec = 2;
  systemd.user.services.cliphist-images.Unit.StartLimitIntervalSec = 0;
  systemd.user.services.cliphist-images.Service.RestartSec = 2;

  # Same trap for the bar and launcher: after a logout, Quickshell restarted with no
  # compositor, hit the start limit, and the next login showed a black screen with no
  # launcher. PartOf stops it with the session (no restart loop between two logins) and
  # starts it again with the new session's environment.
  systemd.user.services.quickshell = {
    Unit.PartOf = [ "graphical-session.target" ];
    Unit.StartLimitIntervalSec = 0;
    Service.RestartSec = 2;
  };

  # AI central memory audit (~/Dev/bhr-tools/ai-central-memory). The SessionEnd hook only leaves a
  # marker; this timer runs the audit at 3 am, or at the next boot if the PC was off
  # (Persistent). Without a marker the script exits at once. The marker and the lock live in
  # Sync, so the first PC that runs the audit does it for both, and the other one skips it.
  systemd.user.services.ai-central-memory-audit = {
    Unit.Description = "AI central memory audit";
    Service = {
      Type = "oneshot";
      Environment = "PATH=/etc/profiles/per-user/ben/bin:/run/current-system/sw/bin";
      ExecStart = "${pkgs.python3}/bin/python3 %h/Dev/bhr-tools/ai-central-memory/tools/audit_lancer.py";
      TimeoutStartSec = "2h";
    };
  };
  systemd.user.timers.ai-central-memory-audit = {
    Unit.Description = "AI central memory audit at night, or after boot if missed";
    Timer = {
      OnCalendar = "*-*-* 03:00:00";
      Persistent = true;
      # Random wait of up to 15 min, so the catch-up after boot does not slow the login.
      RandomizedDelaySec = "15min";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # Using udisks2 to automatically mount external drives when pluged
  services.udiskie = {
    enable = true;
    automount = true;
    tray = "never";
    notify = false;
  };

  services.syncthing = {
    enable = true;

    settings = {
      devices = {
        "server1-nixos" = { id = "AADWYR5-FCCJLK7-Z2JUM2F-PSPAO2W-KSGOWUN-Z3KC3BH-7WAOPQV-2EYN4QT"; };
      };

      folders = {
        "Sync" = {
          path = "/home/ben/Sync";
          devices = [ "server1-nixos" ];
        };
      };
    };
  };

  # Copied as a regular file rather than linked into the Nix store:
  # Syncthing does not load a .stignore that is a symlink.
  home.activation.syncthingIgnore = lib.hm.dag.entryAfter ["writeBoundary"] ''
    install -m 644 ${pkgs.writeText "stignore" ''
      // Claude Code: machine-specific state
      /.claude-sync/claude/.credentials.json
      /.claude-sync/claude/ide
      /.claude-sync/claude/sessions
      /.claude-sync/claude/session-env
      /.claude-sync/claude/shell-snapshots
      /.claude-sync/claude/cache
      /.claude-sync/claude/.last-cleanup
      /.claude-sync/claude/file-history
      /.claude-sync/claude/backups
      /.claude-sync/claude/projects-backup-*
    ''} "${config.home.homeDirectory}/Sync/.stignore"
  '';
}