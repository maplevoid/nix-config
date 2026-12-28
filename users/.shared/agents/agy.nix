{
  lib,
  pkgs,
  ...
}:
let
  config = ../../.config/agy;
  sharedSkills = import ./skills.nix { inherit pkgs; };
  sharedSystemPrompt = ../../.config/agents/SYSTEM.md;

  rtkRewriteScript = pkgs.writeShellScript "rtk-rewrite.sh" ''
    [ "$RTK_DISABLED" = "1" ] && { echo '{"decision": "allow"}'; exit 0; }
    command -v rtk >/dev/null 2>&1 || { echo '{"decision": "allow"}'; exit 0; }

    input=$(cat)
    cmd=$(echo "$input" | ${lib.getExe pkgs.jq} -r '.toolCall.args.CommandLine // empty')

    if [ -z "$cmd" ] || [[ "$cmd" =~ ^[[:space:]]*rtk ]]; then
      echo '{"decision": "allow"}'
      exit 0
    fi

    rewritten=$(rtk rewrite "$cmd" 2>/dev/null || true)

    if [ -n "$rewritten" ] && [ "$rewritten" != "$cmd" ]; then
      ${lib.getExe pkgs.jq} -n --arg rw "$rewritten" '{"decision": "allow", "overwrite": {"CommandLine": $rw}}'
    else
      echo '{"decision": "allow"}'
    fi
  '';

  agy = pkgs.writeShellScriptBin "agy" ''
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

    merge_json "$HOME/.gemini/antigravity-cli/settings.json" "${config}/settings.json"
    merge_json "$HOME/.gemini/config/mcp_config.json" "${config}/mcp.json"

    exec ${lib.getExe pkgs.llm-agents.antigravity-cli} "$@"
  '';
in
{
  # the GUI sibling of agy, sharing ~/.gemini/config with it
  home.packages = [
    agy
    pkgs.unstable.antigravity-hub
  ];

  # global instructions / system prompt for Antigravity
  home.file.".gemini/GEMINI.md".source = "${sharedSystemPrompt}";
  home.file.".gemini/config/GEMINI.md".source = "${sharedSystemPrompt}";

  # antigravity discovery location for skills
  home.file.".gemini/config/skills".source = "${sharedSkills}";

  # hooks configuration and scripts
  home.file.".gemini/config/hooks.json".source = "${config}/hooks.json";
  home.file.".gemini/config/scripts/rtk-rewrite.sh" = {
    source = rtkRewriteScript;
    executable = true;
  };

  # mcp templates
  home.file."Templates/agy-mcp.json".source = "${config}/mcp-template.json";
}
