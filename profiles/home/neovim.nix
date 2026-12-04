{
  config,
  flakeName,
  inputs,
  lib,
  ...
}:

{
  imports = [ inputs.nixvim.homeModules.nixvim ];
  programs = {
    neovide = lib.mkIf (!lib.hasSuffix "server" flakeName) {
      enable = true;
      settings = {
        font = {
          normal = [ (config.stylix.fonts.monospace.name or "MesloLGS NF") ];
          size = config.stylix.fonts.sizes.terminal or 9;
        };
        wsl = false;
      };
    };
    nixvim = {
      enable = true;
      nixpkgs.source = inputs.nixpkgs.outPath;
      colorschemes.catppuccin = {
        enable = true;
        settings = {
          flavour = "mocha";
        };
      };
      plugins = {
        colorizer.enable = true;
        dashboard.enable = true;
        web-devicons.enable = true;
        cmp = {
          enable = true;
          settings.sources = [
            { name = "nvim_lsp"; }
            { name = "path"; }
            { name = "buffer"; }
          ];
          autoEnableSources = true;
        };
        lualine = {
          enable = true;
          settings = {
            options = {
              component_separators = "";
              section_separators = {
                left = "";
                right = "";
              };
            };
          };
        };
        nvim-tree = {
          enable = true;
          openOnSetup = true;
        };
        treesitter = {
          enable = true;
          settings = {
            highlight = {
              enable = true;
            };
          };
        };
      };
      clipboard.providers.wl-copy.enable = lib.mkIf (lib.hasSuffix "server" flakeName) false;
      opts = {
        expandtab = true;
        incsearch = false;
        number = true;
        shiftwidth = 4;
        signcolumn = "yes";
        smartindent = true;
        tabstop = 4;
        termguicolors = true;
        updatetime = 300;
      };
    };
  };
}
