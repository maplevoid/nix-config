{
  lib,
  pkgs,
  username,
  ...
}:
let
  homeDirectory = "/home/${username}";
in
{
  imports = [
    ../.shared/flatpak.nix
    ../.shared/fcitx5.nix
    ../.shared/foot.nix
    ../.shared/niri.nix
    ../.shared/stylix.nix
    ../.shared/agents
  ];

  home = {
    inherit username;
    inherit homeDirectory;
    stateVersion = "25.11";
    sessionVariables.QTSCRCPY_CONFIG_PATH = "${homeDirectory}/.config/qtscrcpy";

    packages = with pkgs; [
      # rebuild the sing-box config from the airport subscription
      (callPackage ./singbox { })
      devenv
      entr
      conda
      virt-manager
      qemu
      vlc
      qtscrcpy
      mission-center
      ripgrep
      lm_sensors
      ffmpeg-full
      mosh

      # from unstable
      unstable.opencode
      unstable.hmcl
      unstable.vscode
      unstable.zellij
    ];
  };

  home.activation.ensureQtScrcpyConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD ${pkgs.coreutils}/bin/mkdir -p "$HOME/.config/qtscrcpy"
  '';

  services.flatpak.packages = [
    "com.qq.QQ"
    "com.tencent.WeChat"
    "com.getpostman.Postman"
    "com.github.tchx84.Flatseal"
    "com.moonlight_stream.Moonlight"
    "com.valvesoftware.Steam"
    "com.google.Chrome"
    "com.jetbrains.IntelliJ-IDEA-Community"
    "com.usebottles.bottles"
    "cn.feishu.Feishu"
    "org.localsend.localsend_app"
    "org.telegram.desktop"
    "org.mozilla.firefox"
    "org.qbittorrent.qBittorrent"
    "org.kde.okular"
    "net.codelogistics.clicker"
    "io.beekeeperstudio.Studio"
    "io.github.giantpinkrobots.flatsweep"
    "com.github.gmg137.netease-cloud-music-gtk"
    "md.obsidian.Obsidian"
  ];

  # bash shell
  programs.fastfetch.enable = true;
  programs.bash.enable = true;
  programs.bash.initExtra = "fastfetch -l linux";
  home.sessionPath = [ "$HOME/.local/bin" ];
  programs.bash.shellAliases = {
    nf = "nix flake new -t github:nix-community/nix-direnv";
    ug = "sudo nixos-rebuild switch --flake ~/.nix-config#thinkbook";
    up = "sudo nix flake update --flake ~/.nix-config && flatpak --user update -y";
    ut = "sudo nixos-rebuild test --flake ~/.nix-config#thinkbook";
    reboot-to-win = "systemctl reboot --boot-loader-entry=auto-windows";
    clean = "sudo nix-collect-garbage -d";
  };

  # starship
  programs.starship.enable = true;
  programs.starship.enableBashIntegration = true;

  # git config (GitHub: maplevoid)
  programs.git.enable = true;
  programs.git.settings.user.name = "maplevoid";
  programs.git.settings.user.email = "2078501847@qq.com";

  # GitHub CLI — after rebuild: gh auth login --hostname github.com --git-protocol ssh --skip-ssh-key
  programs.gh.enable = true;
  programs.gh.settings.git_protocol = "ssh";

  # jj-vcs
  programs.jujutsu.enable = true;
  programs.jujutsu.settings.user.name = "maplevoid";
  programs.jujutsu.settings.user.email = "2078501847@qq.com";

  # direnv
  programs.direnv.enable = true;
  programs.direnv.enableBashIntegration = true;

  # hex local voice dictation
  programs.hex = {
    enable = true;
    autostart = true;
  };

  # install this repo's pre-commit hook (nix-managed, idempotent)
  home.activation.installNixConfigGitHook = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    repo_root="${homeDirectory}/.nix-config"
    if [ -d "$repo_root/.git" ] && [ -f "$repo_root/hooks/pre-commit" ]; then
      mkdir -p "$repo_root/.git/hooks"
      ln -sf "$repo_root/hooks/pre-commit" "$repo_root/.git/hooks/pre-commit"
    fi
  '';
}
