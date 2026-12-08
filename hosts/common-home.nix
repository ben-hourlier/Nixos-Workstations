{ config, pkgs, inputs, lib, ... }:

{
  # ====================================================================
  # --- Module Imports ---
  # ====================================================================

  imports = [
    ../modules/daemons.nix
    ../modules/files.nix
    ../modules/mime.nix
    ../modules/packages.nix
    ../modules/system-actions.nix
    ../modules/theme.nix
    ../modules/vscode
    ../modules/web-apps.nix
    ../modules/whisper-dictate.nix
    ../modules/zsh.nix
  ];

  # ====================================================================
  # --- Core Setup ---
  # ====================================================================
  
  # --- User Information

  home.username = "ben";
  home.homeDirectory = "/home/ben";


  # --- Core Setup ---
  
  programs.home-manager.enable = true;  

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";

    # --- Focus Server ---
    FOCUS_SERVER = "https://focus.bhr-sys.com";

    # --- Drill: the exercise library ---
    DRILL_LIBRARY = "$HOME/Dev/Drill-library";

    # --- Theme ---
    QT_QPA_PLATFORM = "wayland";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    ADW_DISABLE_PORTAL = "1"; 
  };


  # --- Window Manager (Hyprland) ---
  
  wayland.windowManager.hyprland = {
    enable = true;
    package = null; # prevent home manager from installing the same package as configuration.nix
    configType = "hyprlang";
    extraConfig = ''
      source = ~/.config/hypr/main.conf
    '';
    # The systemd user manager outlives a logout. A service that failed between two
    # sessions (start limit hit) would stay down in the next one: clear failures first.
    systemd.extraCommands = [
      "systemctl --user stop hyprland-session.target"
      "systemctl --user reset-failed"
      "systemctl --user start hyprland-session.target"
    ];
  };

  xdg.portal.enable = lib.mkForce false;


  # --- Workspace Overview & Stage Manager ---

  # Started from autostart.conf, like the other Hyprland daemons.
  programs.workspace-manager = {
    enable = true;
    autostart = false;
  };


  # --- Screenshots, Recording & Text Capture ---

  # Started from autostart.conf, like the other Hyprland daemons.
  programs.capture = {
    enable = true;
    autostart = false;
    ocrLanguages = [ "eng" "fra" ];
  };
}