{
  lib,
  pkgs,
  ...
}:
let
  config = ../../.config/pi;
  sharedSkills = import ./skills.nix { inherit pkgs; };
  sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

  pi = pkgs.writeShellScriptBin "pi" ''
    export PATH="${
      lib.makeBinPath [
        pkgs.nodejs
        pkgs.python3
        pkgs.git
        pkgs.ripgrep
        pkgs.fd
        pkgs.jq
        pkgs.unstable.rtk
        pkgs.unstable.codegraph
        pkgs.unstable.zellij
        pkgs.unstable.zellij-mcp-server
      ]
    }:$PATH"

    # merge the repo-managed JSON into the live file and keep local additions
    merge_json() {
      target="$1"
      managed="$2"

      if [ -L "$target" ]; then
        rm "$target"
      fi

      mkdir -p "$(dirname "$target")"
      tmp=$(mktemp "$target.XXXXXX")

      if [ -f "$target" ] && [ -s "$target" ]; then
        ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$target" "$managed" > "$tmp"
      else
        cp "$managed" "$tmp"
      fi

      chmod 0600 "$tmp"

      if [ ! -f "$target" ] || ! cmp -s "$tmp" "$target"; then
        mv "$tmp" "$target"
      else
        rm "$tmp"
      fi
    }

    merge_json "$HOME/.pi/agent/settings.json" "${config}/settings.json"
    merge_json "$HOME/.pi/agent/mcp.json" "${config}/mcp.json"

    exec ${lib.getExe pkgs.llm-agents.pi} "$@"
  '';
in
{
  home.packages = [
    pi
  ];

  # system prompt & skills for Pi
  home.file.".pi/agent/APPEND_SYSTEM.md".source = "${sharedSystemPrompt}";
  home.file.".pi/agent/skills".source = "${sharedSkills}";

  # pi-specific configuration
  home.file.".pi/agent/extensions".source = "${config}/extensions";
  home.file.".pi/agent/prompts".source = "${config}/prompts";
  home.file.".pi/agent/agents".source = "${config}/agents";
  home.file.".pi/agent/pi-permissions.jsonc".source = "${config}/pi-permissions.jsonc";
  home.file.".pi/agent/zentui.json".source = "${config}/zentui.json";
  home.file.".pi/agent/npm/.npmrc".source = "${config}/.npmrc";
  home.file."Templates/pi-mcp.json".source = "${config}/mcp-template.json";

  # reconcile pi's npm and git extensions on rebuild (run in background, non-blocking)
  home.activation.refreshPiNpm = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ${pkgs.systemd}/bin/systemctl --user is-active --quiet graphical-session.target 2> /dev/null; then
      (${pkgs.coreutils}/bin/timeout 180 ${pi}/bin/pi update --extensions -na || true) > /dev/null 2>&1 &
    fi
  '';
}
