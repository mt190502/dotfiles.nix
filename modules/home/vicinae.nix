{
  config,
  lib,
  inputs,
  osConfig ? null,
  pkgs,
  pkgs-unstable,
  system,
  ...
}:

let
  inherit (import "${inputs.self}/lib/substitutions.nix" { inherit lib pkgs pkgs-unstable; })
    resolveTag
    ;
  systemctl = resolveTag "systemctl";
  systemdRun = lib.getExe' pkgs.systemd "systemd-run";
  lockHandler = resolveTag "systemd-lock-handler";
  settings = ''
    {
       "close_on_focus_loss": false,
       "pop_to_root_on_close": true,
       "favicon_service": "google",
       "search_files_in_root": true,
       "global_shortcuts": {
          "toggle": "${if lib.hasSuffix "-darwin" system then "alt+d" else "alt+space"}"
       },
       ${lib.optionalString (lib.hasSuffix "-linux" system) ''
         "theme": {
            "dark": {
               "name": "stylix",
               "icon_theme": "${config.iconthemecfg.dark}"
            }
         },
       ''}
       "favorites": [
          "applications:org.kde.dolphin",
          "applications:org.equicord.equibop",
          "applications:equibop",
          "applications:io.github.ungoogled_software.ungoogled_chromium",
          "applications:io.gitlab.librewolf-community",
          "applications:librewolf",
          "applications:com.valvesoftware.Steam",
          "applications:steam",
          "applications:md.obsidian.Obsidian",
          "applications:com.github.tchx84.Flatseal",
          "applications:com.stremio.Stremio",
          "applications:org.gnome.Calculator",
          "applications:org.signal.Signal",
          "applications:signal",
          "applications:org.gnome.TextEditor"
       ],
       "launcher_window": {
         "layer_shell": {
           "enabled": true,
           "keyboard_interactivity": "exclusive",
           "layer": "top"
         }
       },
       "providers": {
          ${lib.optionalString (lib.hasSuffix "-linux" system) ''
            "applications": {
               "preferences": {
                  "launchPrefix": "${systemdRun} --user --scope --collect --quiet --"
               }
            },
          ''}
          "@CT-7567/raycast-extension-simple-dictionary-0": {
            "entrypoints": {
              "search": {
                "preferences": {
                  "default_language": "en"
                }
              }
            }
          },
          "@khasbilegt/raycast-extension-1password-0": {
             "preferences": {
                "cliPath": "${
                  if osConfig != null then "/run/wrappers/bin/op" else "/usr/local/bin/op"
                }",
                "zshPath": "${
                  if osConfig != null then "/run/current-system/sw/bin/fish" else "/usr/bin/fish"
                }"
             },
             "entrypoints": {
                "item-list": {
                   "alias": "op"
                }
             }
          },
          "@knoopx/vicinae-extension-nix-0": {
             "entrypoints": {
                "home-manager-options": {
                   "alias": "hm"
                },
                "options": {
                   "alias": "nio"
                },
                "packages": {
                   "alias": "nip"
                }
             }
          },
          "@itsmingjie/raycast-extension-word-count-0": {
             "entrypoints": {
                "count": {
                   "alias": "wc"
                }
             }
          },
          "@leiserfg/raycast-extension-ssh-0": {
             "preferences": {
                "terminal": "${config.preferences.terminal}"
             }
          },
          "@mooxl/raycast-extension-deepcast-0": {
             "preferences": {
                "closeRaycastAfterTranslation": false,
                "defaultFormality": "default",
                "defaultTargetLanguage": "TR",
                "onTranslateAction": "view",
                "returnToRootState": false,
                "showFormalityConfig": false,
                "showTransliteration": "whenProvided",
                "source": "selected"
             },
             "entrypoints": {
                "index": {
                   "alias": "deepl"
                }
             }
          },
          "@samlinville/raycast-extension-tailscale-0": {
             "preferences": {
                "tailscalePath": "${lib.getExe pkgs.tailscale}"
             }
          },
          "clipboard": {
             "preferences": {
                "encryption": false,
                "monitoring": true
             }
          },
          "core": {
             "entrypoints": {
                "documentation": {
                   "enabled": false
                },
                "oauth-token-store": {
                   "enabled": false
                },
                "open-config-file": {
                   "enabled": false
                },
                "open-default-config": {
                   "enabled": false
                },
                "report-bug": {
                   "enabled": false
                },
                "sponsor": {
                   "enabled": false
                }
             }
          },
          "manage-shortcuts": {
             "enabled": false
          },
          "power": {
             "enabled": false
          }
       }
    }
  '';

  writeSettings = pkgs.writeShellScript "vicinae-write-settings" ''
    set -euo pipefail
    shopt -s nullglob
    hidden=()
    for path in "$HOME"/.*; do
      case "''${path##*/}" in . | ..) continue ;; esac
      hidden+=("$path")
    done
    target="${config.xdg.configHome}/vicinae/settings.json"
    ${lib.getExe' pkgs.coreutils "mkdir"} -p "${config.xdg.configHome}/vicinae"
    ${resolveTag "jq"} --args \
      '.providers.files.preferences.excludedIndexingPaths = $ARGS.positional' \
      "''${hidden[@]}" <${pkgs.writeText "vicinae-settings.json" settings} >"$target.tmp"
    ${lib.getExe' pkgs.coreutils "mv"} "$target.tmp" "$target"
  '';

  getVicinaeExtensions =
    names:
    map (name: inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system}.${name}) names;
  raycastExtBuilder = inputs.self.legacyPackages.${pkgs.stdenv.hostPlatform.system}.raycastExtensions;
  extensionPackages =
    (getVicinaeExtensions [
      "nix"
      "ssh"
      "stocks"
    ])
    ++ (builtins.attrValues (raycastExtBuilder [
      "1password"
      "chatgpt"
      "deepcast"
      "simple-dictionary"
      "tailscale"
      "word-count"
    ]));
in
{
  config = {
    preferences.menu = lib.mkDefault "vicinae";
    programs.vicinae = lib.mkIf (lib.hasSuffix "-linux" system) {
      enable = true;
      package = pkgs-unstable.vicinae;
      systemd = {
        enable = true;
        autoStart = true;
      };
      extensions = extensionPackages;
      themes = {
        stylix =
          with config.stylix;
          lib.mkDefault {
            meta = {
              version = 1;
              name = "Stylix";
              description = "Stylix theme for Vicinae";
              variant = if polarity == "either" then "light" else polarity;
            };
            colors =
              with config.stylix.customColors.withHashtag;
              with config.lib.stylix.colors.withHashtag;
              {
                core = {
                  inherit background border;
                  accent = active;
                  foreground = text;
                  secondary_background = inactive;
                };
                accents = {
                  blue = base0D;
                  cyan = base0C;
                  green = base0B;
                  magenta = base0E;
                  orange = base09;
                  purple = base0E;
                  red = base08;
                  yellow = base0A;
                };
                list.item = {
                  selection = {
                    background.name = base02;
                    secondary_background = base03;
                  };
                  hover.background = base01;
                };
              };
          };
      };
    };
    xdg.dataFile = lib.mkIf (lib.hasSuffix "-darwin" system) (
      builtins.listToAttrs (
        map (item: {
          name = "vicinae/extensions/${item.name}";
          value.source = item;
        }) extensionPackages
      )
    );
    systemd.user = lib.mkIf (osConfig != null && (lib.hasSuffix "-linux" system)) {
      packages = with pkgs; [ systemd-lock-handler ];
      services = {
        vicinae.Service.ExecStartPre = "${writeSettings}";
        systemd-lock-handler = {
          Unit = {
            Description = "Logind lock event to systemd target translation";
            Documentation = [ "https://sr.ht/~whynothugo/systemd-lock-handler" ];
          };
          Service = {
            Slice = "session.slice";
            ExecStart = lockHandler;
            Type = "notify";
            Restart = "on-failure";
            RestartSec = 10;
          };
          Install.WantedBy = [ "default.target" ];
        };
        vicinae-resume = {
          Unit = {
            Description = "Reconnect Vicinae clipboard after resume";
            After = [ "sleep.target" ];
            PartOf = [ "sleep.target" ];
          };
          Service = {
            Type = "oneshot";
            ExecStart = "${lib.getExe' pkgs.coreutils "true"}";
            ExecStop = "${systemdRun} --user --collect --on-active=5s ${systemctl} --user restart vicinae.service";
            RemainAfterExit = true;
          };
          Install.WantedBy = [ "sleep.target" ];
        };
      };
    };
    home.activation.vicinaeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${writeSettings}
    '';
  };
}
