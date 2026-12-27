## ------------------------------------------------------------------------------------ ##
#  AI Tools Bundle                                                                       #
## ------------------------------------------------------------------------------------ ##
{
  config,
  inputs,
  lib,
  osConfig ? null,
  pkgs,
  ...
}:

let
  colors = import "${inputs.self}/lib/colors.nix" { inherit lib; };
  onePasswordAgentSocketMac = "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
  commonContext = ''
    # NixOS Environment

    - Some packages may not be installed system-wide, such as `python3`.
    - Prefer the repository's documented environment. If a command is unavailable, use `nix shell nixpkgs#<package> -c <command>` instead of installing into an unrelated environment.

    # Skills and Research Sources

    - For repository or domain research, query `roberto` first. If it is unavailable, fails, or has no relevant result, fall back to `roberto-ext`.
    - For work-owned repositories or work-specific knowledge, use `work-mcp` when it is configured. Do not repeat broad research after the repository owner, conventions, and relevant history are established.
    - Record useful research findings in the working plan or final summary.

    ## 1. Establish scope and constraints

    - Restate the requested outcome in concrete terms.
    - Identify safety-sensitive actions: activation, deployment, destructive commands, external writes, service restarts, credentials, or production changes.
    - Separate facts already verified from assumptions and questions.
    - Preserve user changes. Never reset, clean, checkout, or overwrite work you did not create.

    ## 2. Research before editing

    For a new or unfamiliar repository:

    1. Inspect the working directory, repository root, Git status, recent history, and relevant diffs.
    2. Read local instructions and documentation: `AGENTS.md`, `CLAUDE.md`, `README`, `CONTRIBUTING`, build files, and nearby module documentation.
    3. Identify the repository owner and ask focused questions about purpose, architecture, conventions, operational hazards, and prior art. Query `roberto` first; if it is unavailable, fails, or has no relevant result, fall back to `roberto-ext`. For work-owned repositories or work-specific knowledge, use `work-mcp` when configured.
    4. Search the repository for analogous implementations before inventing a new pattern.
    5. Find the native environment and commands. Prefer the project's own package manager, formatter, linter, test runner, build system, and deployment tooling.
    6. For external systems such as Kubernetes, Terraform, APIs, or services, inspect live state through the appropriate MCP or native client when access is available. Do not infer live state from stale files.

    Do not repeat broad research after the repository's ownership, conventions, and relevant history are established. Record the useful findings in the working plan or final summary.

    ## 3. Plan the smallest change

    - Define the files and behavior that must change.
    - Prefer an existing module, resource, helper, or convention over a new abstraction.
    - Keep unrelated cleanup, renames, formatting churn, and refactors out of the patch.
    - For configuration, check generated output and dependency/activation semantics, not only source syntax.
    - For visual or rendering issues, reproduce first and inspect screenshots, pixels, DOM, CSS, computed styles, font loading, or logs as appropriate.
    - Before risky activation, deployment, or external writes, explain the impact and ask for approval when the environment requires it.

    ## 4. Implement safely

    - Make one focused edit at a time.
    - Re-read the changed region and inspect the diff after each logical change.
    - Use exact, targeted edits when possible.
    - Never expose or copy credentials into source, logs, prompts, or command output.
    - On NixOS, if a command is unavailable system-wide, use the project's documented environment or `nix shell nixpkgs#<package> -c <command>`; do not install ad hoc packages into an unrelated environment.

    ## 5. Validate incrementally

    Run the narrowest relevant check first, then broaden it:

    1. Syntax, parse, format, or generated-config checks.
    2. Focused unit, integration, or behavior tests.
    3. Build, type, lint, or evaluation checks required by the repository.
    4. A final status and diff review, including `git diff --check` where applicable.

    For a failed check, diagnose the cause, fix only the relevant issue, and rerun the check. Do not claim success from an unrun or unrelated check. Distinguish dry-run/build validation from activation, deployment, or live verification.

    ## 6. Commit only when requested

    - Do not create a commit unless the user requests it or the task explicitly requires one.
    - Before committing, inspect `git status`, the unstaged diff, and the staged diff. Stage only files belonging to the requested change; never include unrelated user changes.
    - Run `git diff --cached --check` and the repository's required checks before committing. Follow the repository's existing commit-message style.
    - Treat signing, authentication, and pre-commit-hook failures as real blockers. Do not bypass them silently; report the exact failure and leave the changes available for retry.
    - After committing, verify the commit with `git log -1 --oneline` and confirm the remaining `git status`. A commit does not activate, deploy, or restart anything.

    ## 7. Finish with a useful handoff

    Report:

    - what changed and why;
    - files changed, including generated or linked files;
    - research sources and important repository conventions discovered;
    - validation commands and their results;
    - unresolved uncertainty or limitations;
    - any activation, restart, deployment, or manual verification still required.

    If the task is blocked, state the exact blocker and the smallest next action instead of guessing.

    # Subagent Model Selection

    This policy is mandatory until further notice. Never run a subagent on a model other than the two listed here.

    - Heavy work (large refactors, multi-file implementation, deep investigation, long test or build runs): use `commandcode/z-ai/glm-5.3-flash`.
      - Fallback 1: `nanogpt/z-ai/glm-5.3-flash:high`.
      - Fallback 2: if both are unavailable, list the available models and use another model that serves `glm-5.3-flash`.
      - Fallback 3: if that is also unavailable, use a DeepSeek model.
    - Light and fast work (single-file edits, quick lookups, short reviews, summaries): use `commandcode/deepseek/deepseek-v4.1-flash`.
      - Fallback 1: `nanogpt/deepseek/deepseek-v4.1-flash:high`.
      - Fallback 2: if both are unavailable, ask the user which model to use and wait for the answer.
    - Using any other model for subagents is forbidden until a new instruction says otherwise.
  '';
in
{
  imports = [
    inputs.yazi-agent.homeManagerModules.default
    inputs.self.homeModules.work-mcp
  ];

  programs = {
    ########################################
    #
    ## Yazi coding agent
    #
    ########################################
    yazi-agent = {
      enable = true;
      package =
        lib.mkIf
          (
            pkgs.stdenv.hostPlatform.isDarwin
            && lib.any (c: (c.name or c) == "1password") (osConfig.homebrew.casks or [ ])
          )
          (
            with pkgs;
            symlinkJoin {
              name = "yazi-agent-1password";
              paths = [ inputs.yazi-agent.packages.${pkgs.stdenv.hostPlatform.system}.default ];
              nativeBuildInputs = [ makeWrapper ];
              postBuild = ''
                for program in yazi yazi-runtime; do
                  if [ -x "$out/bin/$program" ]; then
                    wrapProgram "$out/bin/$program" --run ${lib.escapeShellArg "if [ -S ${lib.escapeShellArg onePasswordAgentSocketMac} ]; then export SSH_AUTH_SOCK=${lib.escapeShellArg onePasswordAgentSocketMac}; fi"}
                  fi
                done
              '';
            }
          );
      packageName = "yazi-agent";
      configDir = "${config.xdg.configHome}/yazi-agent";
      agent = {
        context = commonContext;
        acp.agents.claude.enable = true;
        mcp.servers = {
          context7 = {
            transport = "http";
            endpoint = "https://mcp.context7.com/mcp";
          };
          exa = {
            transport = "http";
            endpoint = "https://mcp.exa.ai/mcp";
            tokenFile = config.sops.secrets."exa".path;
          };
          gh_grep = {
            transport = "http";
            endpoint = "https://mcp.grep.app";
          };
          roberto = {
            transport = "http";
            endpoint = "http://silverbullet-mcp.silverbullet.svc.cluster.local:8765/mcp";
          };
          roberto-ext = {
            transport = "http";
            endpoint = "https://md.mtaha.dev/mcp";
            tokenFile = config.sops.secrets."roberto".path;
          };
        };
      };
      pinned = {
        autocomplete_max_visible = 10;
        compaction_enabled = true;
        cost_display = "cost_plan";
        follow_up_mode = "all";
        history_mode = "tree";
        mermaid = true;
        notifications = {
          awayOnly = true;
          quietHours = {
            enabled = true;
            start = "23:00";
            end = "08:00";
          };
          outputs = {
            browser = true;
            gotify = {
              enabled = true;
              server = "https://ntfy.mtaha.dev";
              titlesOnly = false;
            };
            terminal = false;
          };
          matrix = lib.mapAttrs (_: on: { gotify = on; }) {
            agent_blocked = true;
            agent_done = true;
            agent_input = true;
            sandbox = true;
            spec_review = true;
            turn_failed = true;
            turn_finished = false;
            usage_limits = true;
          };
        };
        onboarding_shown = true;
        profile_name = osConfig.users.users.${config.home.username}.fullName or config.home.username;
        queue_behavior = "queue";
        request_retries = 2;
        steering_mode = "all";
        storage_cleanup = {
          on = true;
          subagents_days = 7;
          sandboxes_days = 7;
          chats_days = 0;
        };
        transport = "auto";
        tree_filter_mode = "user-only";
      };
      secrets.notifications.gotify = config.sops.secrets."yazi-gotify".path;
      settings = {
        agents = {
          idle_timeout = "15m";
          max_depth = 1;
        };
        default_effort = lib.mkDefault "high";
        extra_dns = [
          "100.100.100.100"
          "1.1.1.1"
          "9.9.9.9"
        ];
        model = lib.mkDefault "z-ai/glm-5.3-flash";
        provider = "commandcode";
        python = "${lib.getExe pkgs.python313}";
        python_verify = false;
        remember_last_selection = true;
        sandbox_bindings =
          lib.optionals (config.sops.secrets ? roberto) [
            {
              type = "filesystem";
              source = config.sops.secrets.roberto.path;
              dest = config.sops.secrets.roberto.path;
              access = "ro";
            }
          ]
          ++ lib.optional (pkgs.stdenv.hostPlatform.isLinux && config.programs.work-mcp.enable) {
            type = "hostport";
            source = "127.0.0.1:${toString config.programs.work-mcp.port}";
            dest = "127.0.0.1:${toString config.programs.work-mcp.port}";
          };
        sandbox_image = "ghcr.io/kreatoo/yazi-docker:latest";
        speed = true;
        start_on_first_prompt = true;
        state_dir = "${config.xdg.stateHome}/yazi-agent";
        uv = "${lib.getExe pkgs.uv}";
      };
      ui = {
        theme = lib.mkIf (config.lib ? stylix) "stylix";
        themes = lib.mkIf (config.lib ? stylix) (
          with config.lib.stylix.colors.withHashtag;
          {
            stylix = {
              name = "Stylix";
              palette = {
                background = base00;
                surface = base01;
                overlay = base02;
                foreground = base05;
                muted = base04;
                dim = base03;
                border = base03;
                accent = base0D;
                success = base0B;
                warning = base0A;
                error = base08;
                info = base0C;
              };
              colors = {
                userMessageBg = base01;
                toolPendingBg = colors.blend 0.4 base01 base02;
                toolSuccessBg = colors.blend 0.4 base01 base02;
                toolErrorBg = colors.blend 0.4 base01 base02;
                toolPanelBg = colors.blend 0.4 base01 base02;
              };
            };
          }
        );
        keybindings = {
          "app.agents.delete" = [ "alt+shift+delete" ];
          "app.agents.new" = [ "alt+shift+n" ];
          "app.clear" = [
            "ctrl+c"
            "alt+shift+q"
          ];
          "app.editor.external" = [ "alt+shift+g" ];
          "app.exit" = [ "alt+shift+x" ];
          "app.message.moveEarlier" = [ "alt+shift+pageUp" ];
          "app.message.moveLater" = [ "alt+shift+pageDown" ];
          "app.model.select" = [ "alt+shift+l" ];
          "app.prompt.stash" = [ "alt+shift+s" ];
          "app.tools.expand" = [ "alt+shift+o" ];
          "app.tree.filter.all" = [ "alt+shift+." ];
          "app.tree.filter.cycleBackward" = [
            "shift+ctrl+o"
            "alt+shift+\\"
          ];
          "app.tree.filter.cycleForward" = [ "alt+shift+/" ];
          "app.tree.filter.default" = [ "alt+shift+7" ];
          "app.tree.filter.labeledOnly" = [ "alt+shift+," ];
          "app.tree.filter.noTools" = [ "alt+shift+8" ];
          "app.tree.filter.userOnly" = [ "alt+shift+9" ];
          "tui.editor.cursorLeft" = [
            "left"
            "alt+shift+b"
          ];
          "tui.editor.cursorLineEnd" = [
            "end"
            "alt+shift+e"
          ];
          "tui.editor.cursorLineStart" = [
            "home"
            "alt+shift+a"
          ];
          "tui.editor.cursorRight" = [
            "right"
            "alt+shift+f"
          ];
          "tui.editor.cursorWordLeft" = [
            "alt+left"
            "alt+b"
            "alt+shift+left"
          ];
          "tui.editor.cursorWordRight" = [
            "alt+right"
            "alt+f"
            "alt+shift+right"
          ];
          "tui.editor.deleteCharForward" = [
            "delete"
            "alt+shift+d"
          ];
          "tui.editor.deleteToLineEnd" = [ "alt+shift+k" ];
          "tui.editor.deleteToLineStart" = [ "alt+shift+u" ];
          "tui.editor.deleteWordBackward" = [
            "alt+backspace"
            "alt+shift+w"
          ];
          "tui.editor.undo" = [ "alt+shift+-" ];
          "tui.editor.yank" = [ "alt+shift+y" ];
          "tui.input.newLine" = [
            "shift+enter"
            "alt+shift+enter"
          ];
          "tui.input.tab" = [ ];
          "tui.select.cancel" = [
            "escape"
            "alt+shift+0"
          ];
          "tui.viewport.follow" = [
            "alt+shift+down"
            "ctrl+shift+down"
          ];
        };
      };
    };
  };
  home = {
    packages = [
      inputs.yazi-agent.packages.${pkgs.stdenv.hostPlatform.system}.tokscale
    ];
  };
}
