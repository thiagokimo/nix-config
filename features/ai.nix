# AI development tools: Claude Code.
{
  flake.modules.homeManager.ai = {pkgs, ...}: {
    home.packages = [pkgs.claude-code];

    # Experimental Code Mode: Claude writes JavaScript that batches tool calls.
    # https://code.claude.com/docs/en/code-mode
    home.sessionVariables.CLAUDE_CODE_EXPERIMENTAL_CODE_MODE = "1";
  };
}
