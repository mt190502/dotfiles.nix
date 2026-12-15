## ------------------------------------------------------------------------------------ ##
#  AI Tools Bundle                                                                       #
## ------------------------------------------------------------------------------------ ##
{
  config,
  inputs,
  lib,
  osConfig ? null,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  colors = import "${inputs.self}/lib/colors.nix" { inherit lib; };
  onePasswordAgentSocket = "${config.home.homeDirectory}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
  commonContext = ''
    # NixOS Environment

    - Some packages may not be installed system-wide, such as `python3`.
    - Prefer the repository's documented environment. If a command is unavailable, use `nix shell nixpkgs#<package> -c <command>` instead of installing into an unrelated environment.

    # Repository Research and Change Workflow

    Use this workflow for repository work. It applies to both Prime Agent and OpenCode.

    # Skills and Research Sources

    - Before inventing a procedure, inspect the repository's local skill directories: `.opencode/skills`, `.prime/agent/skills`, and `.agents/skills`, plus any configured global skill directories. Reuse the most specific existing skill that matches the task.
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
    inputs.self.homeModules.prime-agent
    inputs.self.homeModules.api-auth-sync
    inputs.self.homeModules.work-mcp
  ];

  programs = {
    ########################################
    #
    ## API OAuth auto-refresh
    #
    ########################################
    api-auth-sync.enable = true;

    ########################################
    #
    ## Prime Agent
    #
    ########################################
    prime-agent = {
      enable = true;
      package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.prime-agent;
      context = commonContext;
      settings = {
        skills = [ "${config.home.homeDirectory}/.config/opencode/skills" ];
        mcpServers = {
          context7 = {
            type = "http";
            url = "https://mcp.context7.com/mcp";
          };
          gh_grep = {
            type = "http";
            url = "https://mcp.grep.app";
          };
          exa = {
            type = "http";
            url = "https://mcp.exa.ai/mcp";
            headers = {
              "x-api-key" = "__EXA_API_KEY__";
            };
          };
          roberto = {
            type = "http";
            url = "http://silverbullet-mcp.silverbullet.svc.cluster.local:8765/mcp";
          };
          roberto-ext = {
            type = "http";
            url = "https://md.mtaha.dev/mcp";
            headers = {
              Authorization = "Bearer __ROBERTO_TOKEN__";
            };
          };
        };
      };
      substitutions = {
        __ROBERTO_TOKEN__ = config.sops.secrets."roberto".path;
        __EXA_API_KEY__ = config.sops.secrets."exa".path;
      };
      keybindings = {
        "tui.editor.cursorLeft" = [
          "left"
          "alt+shift+b"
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
        "tui.editor.cursorLineStart" = [
          "home"
          "alt+shift+a"
        ];
        "tui.editor.cursorLineEnd" = [
          "end"
          "alt+shift+e"
        ];
        "tui.editor.jumpForward" = "alt+shift+]";
        "tui.editor.jumpBackward" = "alt+shift+[";
        "tui.editor.deleteCharForward" = [
          "delete"
          "alt+shift+d"
        ];
        "tui.editor.deleteWordBackward" = [
          "alt+backspace"
          "alt+shift+w"
        ];
        "tui.editor.deleteToLineStart" = "alt+shift+u";
        "tui.editor.deleteToLineEnd" = "alt+shift+k";
        "tui.editor.yank" = "alt+shift+y";
        "tui.editor.undo" = "alt+shift+-";
        "tui.input.newLine" = [
          "shift+enter"
          "alt+shift+enter"
        ];
        "tui.input.tab" = [ ];
        "tui.input.copy" = "alt+shift+c";
        "tui.viewport.follow" = [
          "ctrl+shift+down"
          "alt+shift+down"
        ];
        "tui.select.cancel" = [
          "escape"
          "alt+shift+0"
        ];
        "app.clear" = [
          "ctrl+c"
          "alt+shift+q"
        ];
        "app.exit" = "alt+shift+x";
        "app.suspend" = "alt+shift+z";
        "app.model.select" = "alt+shift+l";
        "app.tools.expand" = "alt+shift+o";
        "app.messages.expand" = "alt+shift+p";
        "app.edits.expand" = "alt+shift+j";
        "app.thinking.toggle" = "alt+shift+t";
        "app.heartbeats.open" = "alt+shift+r";
        "app.editor.external" = "alt+shift+g";
        "app.prompt.stash" = "alt+shift+s";
        "app.message.moveEarlier" = "alt+shift+pageUp";
        "app.message.moveLater" = "alt+shift+pageDown";
        "app.clipboard.pasteImage" = [
          "ctrl+v"
          "alt+shift+v"
        ];
        "app.agents.new" = "alt+shift+n";
        "app.agents.delete" = "alt+shift+delete";
        "app.agents.program" = "alt+shift+1";
        "app.agents.rename" = "alt+shift+2";
        "app.tree.foldOrUp" = "alt+shift+home";
        "app.tree.unfoldOrDown" = "alt+shift+end";
        "app.models.save" = "alt+shift+3";
        "app.models.enableAll" = "alt+shift+4";
        "app.models.clearAll" = "alt+shift+5";
        "app.models.toggleProvider" = "alt+shift+6";
        "app.tree.filter.default" = "alt+shift+7";
        "app.tree.filter.noTools" = "alt+shift+8";
        "app.tree.filter.userOnly" = "alt+shift+9";
        "app.tree.filter.labeledOnly" = "alt+shift+,";
        "app.tree.filter.all" = "alt+shift+.";
        "app.tree.filter.cycleForward" = "alt+shift+/";
        "app.tree.filter.cycleBackward" = [
          "shift+ctrl+o"
          "alt+shift+\\"
        ];
      };
      providers = {
        nano-gpt = {
          name = "NanoGPT";
          baseUrl = "https://api.nano-gpt.com/api/v1";
          detailed = true;
          keyFile = config.sops.secrets."nanogpt".path;
        };
        commandcode = {
          name = "CommandCode";
          baseUrl = "https://api.commandcode.ai/provider/v1";
          requiredEndpoints = [ "/chat/completions" ];
          defaultContextWindow = 1000000;
          keyFile = config.sops.secrets."commandcode".path;
        };
      };
      extensions = {
        "permission-modes.ts" = ''
          import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent"

          type Mode = "Build" | "Write"

          const riskyCommands = [
            /\brm\s+/i,
            /\bsudo(?:\s|$)/i,
            /\bdd\s+/i,
            /\bmkfs[^\s"'`]*/i,
            /\bchmod\s+/i,
            /\bchown\s+/i,
            /\bshutdown[^\s"'`]*/i,
            /\breboot[^\s"'`]*/i,
            /\bkill[^\s"'`]*/i,
            /\bmv\s+/i,
            /\btee\s+/i,
            /\bln\s+/i,
            /\bcargo\s+/i,
            /\bpip(?:3)?\s+/i,
            /\bnpm\s+/i,
          ]

          export default function (pi: ExtensionAPI) {
            let activeMode: Mode = "Build"

            function updateStatus(ctx: ExtensionContext) {
              ctx.ui.setStatus("permission-mode", "mode:" + activeMode)
            }

            function setMode(mode: Mode, ctx: ExtensionContext) {
              activeMode = mode
              pi.appendEntry("permission-mode", { mode })
              updateStatus(ctx)
              ctx.ui.notify(mode + " mode enabled", "info")
            }

            async function requestApproval(ctx: ExtensionContext, title: string, action: string) {
              if (!ctx.hasUI) return false
              const choice = await ctx.ui.select(title + ":\n\n" + action, ["Allow", "Block"])
              return choice === "Allow"
            }

            pi.registerFlag("agent-mode", {
              description: "Permission mode: Build or Write",
              type: "string",
            })

            pi.registerCommand("mode", {
              description: "Switch between Build and Write permission modes",
              handler: async (args, ctx) => {
                const requested = args.trim().toLowerCase()
                if (requested === "build") {
                  setMode("Build", ctx)
                  return
                }
                if (requested === "write") {
                  setMode("Write", ctx)
                  return
                }

                const selected = await ctx.ui.select("Permission mode", ["Build", "Write"])
                if (selected === "Build" || selected === "Write") setMode(selected, ctx)
              },
            })

            pi.registerShortcut("tab", {
              description: "Cycle Build and Write permission modes",
              handler: async (ctx) => setMode(activeMode === "Build" ? "Write" : "Build", ctx),
            })

            pi.on("tool_call", async (event, ctx) => {
              if (event.toolName !== "bash" && event.toolName !== "ipython") return

              const input = event.input as Record<string, unknown>
              const action = String(event.toolName === "bash" ? input.command ?? "" : input.code ?? "")

              const containsBashCall = event.toolName === "bash" || /\bbash\s*\(/.test(action)
              if (!containsBashCall) return

              if (activeMode === "Build") {
                const allowed = await requestApproval(ctx, "Build mode approval", action)
                if (!allowed) return { block: true, reason: "Blocked by Build mode" }
                return
              }

              const isRisky = riskyCommands.some((pattern) => pattern.test(action))
              if (!isRisky) return

              const allowed = await requestApproval(ctx, "Write mode risky command", action)
              if (!allowed) return { block: true, reason: "Risky command blocked by Write mode" }
            })

            pi.on("before_agent_start", async (event) => ({
              systemPrompt:
                event.systemPrompt +
                (activeMode === "Build"
                  ? "\n\nPermission mode: Build. Ask for approval before execution."
                  : "\n\nPermission mode: Write. Proceed without approval except for configured risky shell commands."),
            }))

            pi.on("session_start", async (_event, ctx) => {
              const entries = ctx.sessionManager.getEntries()
              const saved = entries
                .filter((entry: { type: string; customType?: string }) =>
                  entry.type === "custom" && entry.customType === "permission-mode"
                )
                .pop() as { data?: { mode?: Mode } } | undefined

              const flag = pi.getFlag("agent-mode")
              if (typeof flag === "string" && flag.toLowerCase() === "write") activeMode = "Write"
              else if (typeof flag === "string" && flag.toLowerCase() === "build") activeMode = "Build"
              else if (saved?.data?.mode === "Build" || saved?.data?.mode === "Write") activeMode = saved.data.mode

              updateStatus(ctx)
            })
          }
        '';
        "terminal-bell.ts" = ''
          import type { ExtensionAPI } from "@earendil-works/pi-coding-agent"

          export default function (pi: ExtensionAPI) {
            pi.on("agent_end", async () => {
              process.stdout.write("\x07")
            })
          }
        '';
      };
    };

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
                    wrapProgram "$out/bin/$program" --run ${lib.escapeShellArg "if [ -S ${lib.escapeShellArg onePasswordAgentSocket} ]; then export SSH_AUTH_SOCK=${lib.escapeShellArg onePasswordAgentSocket}; fi"}
                  fi
                done
              '';
            }
          );
      settings = {
        configDir = "${config.home.homeDirectory}/.config/yazi-agent";
        databasePath = "${config.xdg.stateHome}/yazi-agent/agent.db";
        rememberLastSelection = true;
        socketPath = "${config.xdg.stateHome}/yazi-agent/daemon-v2.sock";
        speed = true;
        startOnFirstPrompt = true;
        stateDir = "${config.xdg.stateHome}/yazi-agent";
        theme = lib.mkIf (config.lib ? stylix) "stylix";
        provider = {
          id = "nanogpt";
          model = lib.mkDefault "z-ai/glm-5.3-flash";
          effort = lib.mkDefault "high";
        };
        preferences = {
          autocomplete_max_visible = 10;
          compaction_enabled = true;
          mermaid = true;
          steering_mode = "all";
          follow_up_mode = "all";
          transport = "auto";
          request_retries = 2;
          tree_filter_mode = "user-only";
          history_mode = "tree";
          profile_name = osConfig.users.users.${config.home.username}.fullName or config.home.username;
          onboarding_shown = true;
          notifications = {
            awayOnly = true;
            quietHours = {
              enabled = true;
              start = "23:00";
              end = "08:00";
            };
            outputs = {
              browser = true;
              terminal = false;
              gotify = {
                enabled = true;
                server = "https://ntfy.mtaha.dev";
                titlesOnly = false;
              };
            };
            matrix = lib.mapAttrs (_: on: { gotify = on; }) {
              sandbox = true;
              agent_blocked = true;
              agent_input = true;
              agent_done = true;
              turn_finished = false;
              turn_failed = true;
              spec_review = true;
            };
          };
        };
        notifications.tokenFiles.gotify = config.sops.secrets."yazi-gotify".path;
        python = {
          executable = "${lib.getExe pkgs.python313}";
          uv = "${lib.getExe pkgs.uv}";
          verify = false;
        };
        tools = {
          mode = "";
          allow = [ ];
          deny = [ ];
        };
        agents = {
          idleTimeout = "15m";
          maxDepth = 1;
        };
        sandbox = {
          socket = "";
          image = "ghcr.io/kreatoo/yazi-docker:latest";
          extraDNS = [
            "100.100.100.100"
            "1.1.1.1"
            "9.9.9.9"
          ];
          bindings =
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
        };
        packages = [ ];
        plugins = { };
      };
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
      skills.main = "${config.home.homeDirectory}/.config/opencode/skills";
      providers = { };
      mcps = {
        context7 = {
          transport = "http";
          endpoint = "https://mcp.context7.com/mcp";
        };
        gh_grep = {
          transport = "http";
          endpoint = "https://mcp.grep.app";
        };
        exa = {
          transport = "http";
          endpoint = "https://mcp.exa.ai/mcp";
          tokenFile = config.sops.secrets."exa".path;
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

    ########################################
    #
    ## OpenCode
    #
    ########################################
    opencode = {
      enable = false;
      enableMcpIntegration = true;
      package = pkgs-unstable.opencode;
      context = commonContext;
      skills = { };
      settings = {
        # theme = "flexoki";
        plugin = [
          "opencode-antigravity-auth@latest"
          "@slkiser/opencode-quota"
        ];
        mcp = {
          context7 = {
            type = "remote";
            url = "https://mcp.context7.com/mcp";
          };
          gh_grep = {
            type = "remote";
            url = "https://mcp.grep.app";
          };
          exa = {
            type = "remote";
            url = "https://mcp.exa.ai/mcp";
            headers = {
              "x-api-key" = "{file:${config.sops.secrets."exa".path}}";
            };
          };
          roberto = {
            type = "remote";
            url = "http://silverbullet-mcp.silverbullet.svc.cluster.local:8765/mcp";
          };
          roberto-ext = {
            type = "remote";
            url = "https://md.mtaha.dev/mcp";
            headers = {
              Authorization = "Bearer {file:${config.sops.secrets."roberto".path}}";
            };
          };
        };
        agent = {
          "build" = {
            mode = "primary";
            permission = {
              bash = "ask";
            };
          };
          "Write" = {
            permission = {
              bash = {
                "*" = "allow";
                "rm *" = "ask";
                "sudo *" = "ask";
                "dd *" = "ask";
                "mkfs*" = "ask";
                "chmod *" = "ask";
                "chown *" = "ask";
                "shutdown*" = "ask";
                "reboot*" = "ask";
                "kill*" = "ask";
                "mv *" = "ask";
                "tee *" = "ask";
                "ln *" = "ask";
                "cargo *" = "ask";
                "pip *" = "ask";
                "npm *" = "ask";
              };
            };
          };
        };
        provider = {
          "nano-gpt" = {
            name = "NanoGPT";
            npm = "@ai-sdk/openai-compatible";
            options = {
              baseURL = "https://api.nano-gpt.com/api/v1";
              apiKey = "{file:${config.sops.secrets."nanogpt".path}}";
            };
          };
          commandcode = {
            name = "CommandCode";
            npm = "@ai-sdk/openai-compatible";
            options = {
              baseURL = "https://api.commandcode.ai/provider/v1";
              apiKey = "{file:${config.sops.secrets."commandcode".path}}";
            };
          };
        };
      };
    };
  };
  home = {
    packages = [
      inputs.yazi-agent.packages.${pkgs.stdenv.hostPlatform.system}.tokscale
    ];
    sessionVariables.OPENCODE_CONFIG_DIR = "${config.home.homeDirectory}/.config/opencode/config.d";
    file = {
      "${config.programs.yazi-agent.settings.configDir}/AGENTS.md".text = commonContext;
      ".config/opencode/config.d/.keep".text = "";
      ".config/opencode/config.d/AGENTS.md".text = commonContext;
      ".config/opencode/skills/.keep".text = "";
      ".config/opencode/plugin/terminal-bell.ts".text = ''
        import type { Plugin } from "@opencode-ai/plugin"
        export const TerminalBell: Plugin = async ({ project, client, $, directory, worktree }) => {
          return {
            event: async ({ event }) => {
              if (event.type === "session.idle") {
                await Bun.write(Bun.stdout, "\x07")
              }
            }
          }
        }
      '';
      ".config/opencode/plugin/commandcode.ts".text = ''
        import type { Plugin } from "@opencode-ai/plugin"

        interface CommandCodeModel {
          id: string
          context_length?: number
          supported_endpoints?: string[]
        }

        export default (async () => {
          let models: Record<string, any> = {}

          try {
            const res = await fetch("https://api.commandcode.ai/provider/v1/models")
            if (res.ok) {
              const data = (await res.json()) as { data?: CommandCodeModel[] }
              for (const model of data.data ?? []) {
                if (!(model.supported_endpoints ?? []).includes("/chat/completions")) continue
                models[model.id] = {
                  name: model.id.split("/").pop() ?? model.id,
                  limit: { context: model.context_length ?? 1000000, output: 16384 },
                  modalities: { input: ["text"], output: ["text"] },
                }
              }
            }
          } catch {
            // API not reachable yet
          }

          return {
            config: (cfg) => {
              cfg.provider ??= {}
              cfg.provider.commandcode ??= { models: {} }
              cfg.provider.commandcode.models = {
                ...models,
                ...(cfg.provider.commandcode.models ?? {}),
              }
            },
          }
        }) satisfies Plugin
      '';
    };
  };
}
