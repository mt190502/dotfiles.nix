{
  config,
  flakeName,
  hostPlatform,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) getExe getExe';
  fastfetch = getExe config.programs.fastfetch.package;
  gh = getExe pkgs.gh;
  git = getExe pkgs.git;
  grc = getExe pkgs.grc;
  hugo = getExe pkgs.hugo;
  lsd = getExe pkgs.lsd;
  telnet = getExe' pkgs.inetutils "telnet";
  trash = getExe' pkgs.trash-cli "trash";
  yt-dlp = getExe pkgs.yt-dlp;
  home = config.home.homeDirectory;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  rebuildCmd =
    if isDarwin then
      "darwin-rebuild"
    else
      "nixos-rebuild" + lib.optionalString (hostPlatform == "avf") " --max-jobs 2 --cores 2";
  readlink = getExe' pkgs.coreutils "readlink";
  fishPlugins = inputs.self.legacyPackages.${pkgs.stdenv.hostPlatform.system}.fishPlugins;
in
{
  programs.fish = {
    enable = true;
    functions = {
      cd = ''
        builtin cd $argv
        if status is-interactive
          ${lsd}
        end
      '';
      gitrestore = "${git} checkout $(${git} rev-list -n 1 HEAD -- $argv)^ -- $argv";
      mapscii = "${telnet} mapscii.me";
      neval = "nix eval --raw --impure --expr \"with import <nixpkgs> {}; lib.getExe pkgs.$argv\"";
      nevalcd = "cd $(nix eval --raw nixpkgs#$argv.outPath)";
      nevalp = "nix eval nixpkgs#$argv.outPath";
      rebuild = ''
        set -l flake "${home}/.config/dotfiles.nix"
        set -l cmd ${flakeName}
        set -l dry_run false
        for arg in $argv
          switch $arg
            case --dry-run
              set dry_run true
          end
        end

        echo "Building $cmd..."
        sudo ${rebuildCmd} build --flake $flake#$cmd
        if test $status -ne 0
          return 1
        end
        echo ""

        set -l newsys (${readlink} -f result)
        _rebuilddiff $newsys
        rm -f result

        if test "$dry_run" = true
          return
        end

        read -P "Switch to new configuration? [y/N] " confirm
        if test "$confirm" = "y" -o "$confirm" = "Y"
          sudo ${rebuildCmd} switch --flake $flake#$cmd
        else
          echo "Aborted."
        end
      '';
      shell = "nix shell nixpkgs#$argv";
      sysdup = ''
        set -l flake "${home}/.config/dotfiles.nix"
        set -l cmd ${flakeName}
        set -l dry_run false
        for arg in $argv
          switch $arg
            case --dry-run
              set dry_run true
          end
        end

        echo "Updating channels and flake inputs..."
        nix-channel --update && sudo nix-channel --update
        nix flake update --flake $flake
        echo ""

        echo "Building $cmd..."
        sudo ${rebuildCmd} build --flake $flake#$cmd
        if test $status -ne 0
          return 1
        end
        echo ""

        set -l newsys (${readlink} -f result)
        _rebuilddiff $newsys
        rm -f result

        if test "$dry_run" = true
          return
        end

        read -P "Switch to new configuration? [y/N] " confirm
        if test "$confirm" = "y" -o "$confirm" = "Y"
          sudo ${rebuildCmd} switch --flake $flake#$cmd
        else
          echo "Aborted."
        end
      '';
      ufshell = "NIXPKGS_ALLOW_UNFREE=1 nix shell --impure nixpkgs#$argv";
      watchdiff = ''
        if test (count $argv) -lt 1
          echo "Usage: watchdiff <command>"
          return 1
        end

        set targetfile $argv[1]
        if not test -f $targetfile
          echo "File $targetfile does not exist."
          return 1
        end

        set oldfile_tmp (mktemp)
        cat $targetfile > $oldfile_tmp
        echo "Watching $targetfile for changes. Press Ctrl+C to stop."
        while true
          ${lib.getExe' pkgs.fswatch "fswatch"} --event Updated --one-event $targetfile >/dev/null
          or break
          set newfile_tmp (mktemp)
          cat $targetfile > $newfile_tmp
          clear

          echo "=== "(date)" ==="
          echo ""
          ${lib.getExe' pkgs.diffutils "diff"} --color=always -u $oldfile_tmp $newfile_tmp

          rm -f $oldfile_tmp
          set oldfile_tmp $newfile_tmp
        end
        rm -f $oldfile_tmp $newfile_tmp 2>/dev/null
      '';
      workmode = ''
        set mode (test (count $argv) -gt 0; and echo $argv[1])
        if [ "$fish_history" = "work" -a "$mode" != "false" ]
          return
        end
        function _tide_item_workmode
          _tide_print_item workmode $tide_workmode_icon' ' "WorkMode"
        end
        set -Ux tide_workmode_icon ""
        set -Ux tide_workmode_color 00BBFF
        funcsave --quiet _tide_item_workmode

        if [ "$mode" = "true" ]
          set -Ux default_left_prompt_items $tide_left_prompt_items
          set -Up tide_left_prompt_items workmode
          alias --save ssh="ssh -i ${home}/.ssh/id_ed25519_work" &>/dev/null
          alias --save scp="scp -i ${home}/.ssh/id_ed25519_work" &>/dev/null
          set -Ux GIT_SSH_COMMAND "ssh -i ${home}/.ssh/id_ed25519_work"
          set -Ux fish_history "work"
          tide reload
        else
          set -Ux tide_left_prompt_items $default_left_prompt_items
          functions --erase ssh 2>/dev/null; and functions --erase scp 2>/dev/null
          set -Ue GIT_SSH_COMMAND
          set -Ux fish_history "fish"
          tide reload
        end
      '';
      _rebuilddiff_paths = ''
        # Args: 1=old path-list file, 2=new path-list file, [3]=old system path, [4]=new system path
        set -l tmp_old $argv[1]
        set -l tmp_new $argv[2]
        set -l added_n (comm -13 $tmp_old $tmp_new | wc -l | string trim)
        set -l removed_n (comm -23 $tmp_old $tmp_new | wc -l | string trim)

        if test $added_n -eq 0 -a $removed_n -eq 0
          echo "No path changes (closures are identical)."
          return
        end

        # narSize per path (individual size, NOT closure size) via compact JSON
        set -l bytes (comm -13 $tmp_old $tmp_new | xargs -r nix path-info --json 2>/dev/null | grep -oE '"narSize":[0-9]+' | grep -oE '[0-9]+' | awk '{s+=$1} END{print s+0}')
        set -l size_note ""
        if test -n "$bytes" -a "$bytes" -gt 0
          set size_note ", "(numfmt --to=iec-i --suffix=B $bytes)" new store data"
        end
        echo "New paths: $added_n$size_note"
        echo "Removed paths: $removed_n"

        if test (count $argv) -ge 4
          set -l sz_old (nix path-info -S $argv[3] 2>/dev/null | awk '{print $2}')
          set -l sz_new (nix path-info -S $argv[4] 2>/dev/null | awk '{print $2}')
          if test -n "$sz_old" -a -n "$sz_new" -a "$sz_new" != "$sz_old"
            set -l d (math -- $sz_new - $sz_old)
            set -l dsign "+"
            set -l dabs $d
            if test $d -lt 0
              set dsign "-"
              set dabs (math -- 0 - $d)
            end
            echo "Closure size: "(numfmt --to=iec-i --suffix=B $sz_old)" -> "(numfmt --to=iec-i --suffix=B $sz_new)" (delta $dsign"(numfmt --to=iec-i --suffix=B $dabs)")"
          end
        end

        set -l tmp_anames (mktemp)
        set -l tmp_rnames (mktemp)
        comm -13 $tmp_old $tmp_new | sed -E 's|.*/[a-z0-9]{32}-||' | sort -u > $tmp_anames
        comm -23 $tmp_old $tmp_new | sed -E 's|.*/[a-z0-9]{32}-||' | sort -u > $tmp_rnames
        set -l rebuilt (comm -12 $tmp_anames $tmp_rnames)
        set -l rebuilt_n (count $rebuilt)
        rm -f $tmp_anames $tmp_rnames

        if test $rebuilt_n -gt 0
          echo "Rebuilt WITHOUT version change (invisible to version diff): $rebuilt_n"
          set -l pkg_rebuilt (printf '%s\n' $rebuilt | grep -E -- '-[0-9]')
          set -l pkg_n (count $pkg_rebuilt)
          if test $pkg_n -gt 0
            for p in $pkg_rebuilt[1..15]
              echo "  - $p"
            end
            if test $pkg_n -gt 15
              echo "  ... and "(math $pkg_n - 15)" more"
            end
          end
          set -l artifacts (math $rebuilt_n - $pkg_n)
          if test $artifacts -gt 0
            echo "  (+ $artifacts config/build artifacts not shown)"
          end
        end
      '';

      _rebuilddiff = ''
        set -l oldsys /run/current-system
        set -l newsys $argv[1]
        if test -z "$newsys"
          echo "No system path provided"
          return 1
        end

        set -l tmp_old (mktemp)
        set -l tmp_new (mktemp)
        nix path-info -r $oldsys 2>/dev/null | sort > $tmp_old
        nix path-info -r $newsys 2>/dev/null | sort > $tmp_new

        echo "Diffing $oldsys -> $newsys"
        echo ""
        echo "=== Summary ==="
        _rebuilddiff_paths $tmp_old $tmp_new $oldsys $newsys
        echo ""

        echo "=== Package version changes ==="
        set -l vdiff (nix store diff-closures $oldsys $newsys 2>/dev/null)
        if test -n "$vdiff"
          printf '%s\n' $vdiff
        else
          echo "None."
        end
        echo ""

        echo "=== New/removed files in /etc (non-hash) ==="
        diff -rq $oldsys/etc $newsys/etc 2>/dev/null | grep -vE 'cachedir|nix/store' | head -40
        echo ""
        ${
          if isDarwin then
            ""
          else
            ''
              echo "=== Changed systemd units ==="
              diff -rq $oldsys/etc/systemd $newsys/etc/systemd 2>/dev/null | grep -E '\.service($| )' | grep -v 'home-manager' | head -20
              echo ""

              set -l old_hm (find $oldsys/etc/systemd/system -maxdepth 1 -name 'home-manager-*.service' 2>/dev/null | head -1 | xargs -r grep -hoE '/nix/store/[a-z0-9]+-home-manager-generation' 2>/dev/null | head -1)
              set -l new_hm (find $newsys/etc/systemd/system -maxdepth 1 -name 'home-manager-*.service' 2>/dev/null | head -1 | xargs -r grep -hoE '/nix/store/[a-z0-9]+-home-manager-generation' 2>/dev/null | head -1)
              if test -n "$old_hm" -a -n "$new_hm" -a "$old_hm" != "$new_hm"
                echo "=== Home-manager files diff ==="
                diff -rq $old_hm/home-files $new_hm/home-files 2>/dev/null | head -40
                echo ""
              end
            ''
        }
        rm -f $tmp_old $tmp_new
      '';
    };
    generateCompletions = false;
    plugins = map (name: {
      inherit name;
      src = fishPlugins.${name};
    }) (builtins.attrNames fishPlugins);
    shellAliases = {
      #~ System
      cp = "cp -i";
      crontab = "crontab -i";
      ls = lsd;
      lsgens = "sudo nix-env --list-generations --profile /nix/var/nix/profiles/system | sort -r";
      mv = "mv -i";
      rm = "rm -i";
      srm = "${trash} -i";
      sysclean = lib.mkDefault (
        if isDarwin then
          "nix-collect-garbage -d && sudo nix-collect-garbage -d"
        else
          "nix-collect-garbage -d && sudo nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot"
      );

      #~ Git
      gita = "${git} add -A";
      gitb = "${git} branch";
      gitc = "${git} clone";
      gitca = "${git} commit -a";
      gitcm = "${git} commit -m";
      gitch = "${git} checkout";
      gitp = "${git} push";
      gitpp = "${git} pull";

      #~ Utilities
      aie = "${gh} copilot explain";
      ais = "${gh} copilot suggest";
      ff = "${fastfetch}";
      passgen = "cat /dev/urandom | tr -dc [:alnum:] | head -c";

      tmp = "cd ~/.tmp";
      yt-album = "${yt-dlp} --config-locations ${home}/.config/yt-dlp/music -o \"${home}/Music/Albums/%(album)s - %(artist)s/%(playlist_autonumber)02d - %(track)s.%(ext)s\"";
      yt-music = "${yt-dlp} --config-locations ${home}/.config/yt-dlp/music -o \"${home}/Music/Artists/%(artist)s/%(album)s/%(title)s.%(ext)s\"";
    }
    // lib.optionalAttrs (!lib.hasSuffix "server" flakeName) {
      tldr = "${getExe pkgs.cht-sh}";
    };
    shellInit = ''
      #################################################
      #### Fish Variables
      #################################################
      set fish_greeting ""
      if not set -q TERM; or test "$TERM" = dumb
        set -gx TERM xterm-256color
      end

      #################################################
      #### Home specific fish variables
      #################################################
      export PATH="${home}/.local/share/JetBrains/Toolbox/scripts:${home}/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/bin:/sbin:${home}/.nix-profile/sbin:${home}/.nix-profile/bin:/run/wrappers/bin:/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:${home}/.local/share/flatpak/exports/bin:/var/lib/flatpak/exports/bin:/opt/homebrew/bin:$PATH";
      export XDG_DATA_DIRS="${home}/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:${home}/.local/share:/usr/local/share:/usr/share:${home}/.nix-profile/share:$XDG_DATA_DIRS";

      #################################################
      #### Applications
      #################################################
      #~ common ~#
      ${hugo} completion fish | source

      #~ grc ~#
      for cmd in g++ gas head make ld ping6 tail traceroute6 $( ls ${pkgs.grc}/share/grc/ | grep -vE 'jobs|systemctl' )
        set cmd "$(echo $cmd | sed 's/conf\.//g')"
        type "$cmd" >/dev/null 2>&1 && alias "$cmd"="${grc} --colour=auto $cmd"
      end

      #~ tide fix (https://github.com/IlanCosman/tide/issues/622#issuecomment-3845573685) ~#
      set -gx tide_character_vi_icon_default "❯"
    '';
    loginShellInit = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
      ''
        if [ "$(tty)" = "/dev/tty1" ]
          export $(${pkgs.systemd}/lib/systemd/user-environment-generators/30-systemd-environment-d-generator)
          ${getExe' pkgs.dbus "dbus-update-activation-environment"} --systemd --all
      ''
      + (
        if (config.preferences.desktopenv == "sway") then
          ''
            XDG_CURRENT_DESKTOP=sway sway &>${home}/.cache/swaywm.log
          ''
        else if (config.preferences.desktopenv == "plasma") then
          ''
            XDG_CURRENT_DESKTOP=KDE startplasma-wayland &>${home}/.cache/plasma.log
          ''
        else if (config.preferences.desktopenv == "slop") then
          ''
            # oo7 already provides org.freedesktop.secrets for every user session.
            slop-session --no-secret-service &>${home}/.cache/slop.log
          ''
        else
          ''
            echo "No WM set in preferences, skipping session start" >&2
          ''
      )
      + ''
        end
      ''
    );
  };
}
