# AI development tools: Claude Code.
{
  flake.modules.homeManager.ai = {pkgs, ...}: {
    home.packages = [
      pkgs.claude-code
      # Opt-in to the experimental Code Mode, where Claude writes JavaScript
      # that batches tool calls. Plain `claude` keeps Claude in Chrome working.
      # https://code.claude.com/docs/en/code-mode
      (pkgs.writeShellScriptBin "claude-code-mode" ''
        CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1 exec ${pkgs.claude-code}/bin/claude "$@"
      '')
    ];
  };
}
