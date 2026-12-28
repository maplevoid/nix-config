{ pkgs, ... }: {
  stylix = {
    enable = true;
    autoEnable = true;
    overlays.enable = false;

    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/material-darker.yaml";

    cursor.name = "Bibata-Modern-Ice";
    cursor.package = pkgs.bibata-cursors;
    cursor.size = 24;

    icons.enable = true;
    icons.dark = "Adwaita";
    icons.package = pkgs.adwaita-icon-theme;

    # fonts are installed system-widely, so just set the names here
    fonts = {
      serif.name = "Noto Serif CJK SC";
      sansSerif.name = "Noto Sans CJK SC";
      monospace.name = "AdwaitaMono Nerd Font";
    };

    # Stylix's ~/.themes/adw-gtk3:ro symlink override breaks Flatpak Steam after HM rebuilds.
    targets.gtk.flatpakSupport.enable = false;
  };

  xdg.configFile."swaylock/".source = ../.config/swaylock;
  xdg.configFile."swayidle/".source = ../.config/swayidle;
  xdg.configFile."waybar/".source = ../.config/waybar;
  xdg.configFile."wofi/".source = ../.config/wofi;
  xdg.configFile."hokum/".source = ../.config/hokum;
}
