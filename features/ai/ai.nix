# AI development tools: Claude Code and OpenCode.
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

    # OpenCode reaches Claude through its "Claude Agent" integration, which
    # drives the Claude Code CLI with its own `claude auth login`, so it uses
    # the Claude subscription without API keys. Putting claude-code on
    # OpenCode's PATH keeps that working when it is launched outside a shell.
    # Connect once per machine: `opencode auth login claude-agent`. An
    # `opencode.jsonc` OpenCode created would override the managed
    # `opencode.json`, so delete it.
    # https://opencode.ai/docs/providers
    programs.opencode = {
      enable = true;
      extraPackages = [pkgs.claude-code];
      settings = {
        # The newest Opus that Claude Agent lists (`opencode models`).
        model = "claude-agent/claude-opus-5-6";
        # OpenCode allows every command by default and has no counterpart to
        # Claude Code's auto-mode classifier, so ask before the destructive
        # Firebase commands its rules soft-block. The last matching rule wins.
        # https://opencode.ai/docs/permissions
        permissions = [
          {
            action = "shell";
            resource = "firebase deploy *";
            effect = "ask";
          }
          {
            action = "shell";
            resource = "firebase firestore:delete *";
            effect = "ask";
          }
        ];
      };
      # Point OpenCode at Claude Code's memory files, so both tools share one
      # store. Project CLAUDE.md files need nothing: OpenCode reads them where
      # there is no AGENTS.md.
      context = ./opencode-agents.md;
      validateFiles.config = true;
    };
  };
}
