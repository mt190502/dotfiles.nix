# mt190502's Dotfiles

A modular, cross-platform Nix configuration using flake-parts. Supports NixOS, macOS (nix-darwin), and standalone Home Manager.

## Structure

```sh
├── assets/                    # Wallpapers, screenshots, etc.
├── hosts/                     # Host-specific configurations
│   ├── <hostname>/            # Per-host config
│   │   ├── home/              # Home-manager overrides
│   │   ├── host/              # NixOS/Darwin system overrides
│   │   ├── config.nix         # Host configuration (platform, modules, profiles, etc.)
│   │   └── disko.nix          # NixOS disk configuration (if applicable)
│   └── flake-module.nix       # Build logic (nixosConfigurations, darwinConfigurations, homeConfigurations)
├── lib/                       # Shared helper functions (importers, substitutions)
├── modules/                   # Reusable modules
│   ├── darwin/                # Darwin modules
│   ├── home/                  # Home-manager modules
│   │   ├── preferences.nix    # User preferences (terminal, wm, menu, etc.)
│   │   └── scripts/           # User scripts with substitution support
│   ├── nixos/                 # NixOS modules
│   └── flake-module.nix       # Module builder
├── packages/                  # Custom packages (dolphin, jetbrains-toolbox, etc.)
│   └── flake-module.nix       # Package builder
├── profiles/                  # Configuration bundles
│   ├── home/                  # Home-manager profiles (ai, cloud, development, sway, etc.)
│   └── nixos/                 # NixOS profiles
├── secrets/                   # Encrypted secrets (using sops)
│   ├── <username>/            # User-specific secrets
│   │   └── <secretname>/      # Encrypted secret dir
│   │       ├── config.nix     # Secret configuration (e.g., environment variables)
│   │       └── secretfile     # Encrypted file (e.g., .env, credentials.json, etc.)
│   └── flake-module.nix       # Secret management logic
├── users/                     # User-level defaults
│   └── <username>/            # User-specific base config
│       ├── darwin.nix         # Darwin user config
│       ├── default.nix        # Centralized user config (imported by all platforms)
│       ├── home.nix           # Home-manager user config
│       └── nixos.nix          # NixOS user config
└── flake.nix                  # Flake entry point
```

## Hosts

| Host                                                                             | Description                                                                     | Screenshot                                                |
|----------------------------------------------------------------------------------|---------------------------------------------------------------------------------|-----------------------------------------------------------|
| [lenovo-thinkpad-e14-nixos-personal](./hosts/lenovo-thinkpad-e14-nixos-personal) | Laptop running a AMD Ryzen 5 7530U, 16GB of RAM and a AMD Barcelo Graphics      | ![image](./assets/lenovo-thinkpad-e14-nixos-personal.png) |
| [macbook-m3-air-darwin-work](./hosts/macbook-m3-air-darwin-work)                 | MacBook Air M3 Workstation Setup with nix-darwin and home-manager               | ![image](./assets/macbook-m3-air-darwin-work.jpeg)        |
| [msi-h510m-pro-nixos-personal](./hosts/msi-h510m-pro-nixos-personal)             | Desktop pc running a Intel i5-11400, 32GB of RAM and a MSI RX570 OC Edition 4GB | ![image](./assets/msi-h510m-pro-nixos-personal.png)       |
| [openwrt-190502](./hosts/openwrt-190502)                                         | ASUS RT-AX53U router image built with the OpenWrt ImageBuilder                  | ![image](./assets/openwrt-190502.png)                     |
| [pixel-10-pro-nixos-personal](./hosts/pixel-10-pro-nixos-personal)               | Google Pixel 10 Pro AVF Terminal running NixOS with headless configuration      | ![image](./assets/pixel-10-pro-nixos-personal.png)        |
| [raspberry-pi-5-nixos-server](./hosts/raspberry-pi-5-nixos-server)               | Raspberry Pi 5 server running NixOS with headless configuration                 | ![image](./assets/raspberry-pi-5-nixos-server.png)        |
| [zimaboard-832-nixos-server](./hosts/zimaboard-832-nixos-server)                 | ZimaBoard 832 server running NixOS with headless configuration                  | ![image](./assets/zimaboard-832-nixos-server.png)         |

## Architecture

### Layered Configuration

Configuration is organized in three layers, from generic to specific. This pattern applies to all platforms (NixOS, Darwin, Home Manager):

1. **`modules/`** — Reusable, platform-agnostic modules (e.g. `modules/home/`, `modules/nixos/`, `modules/darwin/`). Shared across all users and hosts.
2. **`users/<username>/`** — User-level defaults (e.g. `users/taha/`). Applies base config per user, regardless of host.
3. **`hosts/<hostname>/`** — Host-specific overrides (e.g. `home/` for user-level, `host/` for system-level). The most specific layer; overrides or extends user and module defaults for a particular machine.

Each layer inherits from the one above it, allowing shared defaults in `modules/` and `users/` while enabling per-host customization in `hosts/`.

### Host Configuration

Each host has `config.nix` defining:

```nix
{
  stateVersion = "25.11";
  platform = "nixos" | "darwin" | "home" | "rpi" | "avf" | "openwrt";
  arch = "x86_64-linux" | "aarch64-darwin" | "aarch64-linux";
  users = [ "taha" ];      # NixOS/Darwin only
  user = "taha";           # Home only
  modules = [ "docker" "pipewire" ... ];
  profiles = [ "development" "sway" ... ];
  packages = [ "recidia" ... ];
  nixSettings = { experimental-features = [ "nix-command" "flakes" ]; };
  extraConfig = _: { };
}
```

## Installation

<details>
  <summary>NixOS Setups</summary>

- First, clone this repository to your system

  ```bash
  git clone <this-repo>
  cd dotfiles.nix
  ```

- Then, set up user and system configurations

  - For user configuration, change the username in the [users/](./users/) and `hosts/YOUR_CONFIG/home` directory
  - For system configuration, change the [hosts/](./hosts/) directory

- Then, set up disko configuration for your system (if you haven't already). Change
the `hosts/YOUR_CONFIG/disko.nix` file according to your disk layout. After that,
you can use the disko scripts to partition and format your disks.

  ```bash
  sudo nix run github:nix-community/disko -- --mode disko hosts/YOUR_CONFIG/disko.nix
  ```

- After that, you can install NixOS on your system using the following command:

  ```bash
  sudo nixos-install --root /mnt --flake .#YOUR_CONFIG
  ```

- If your host uses `clevis` module (initrd SSH for remote unlock), generate initrd SSH host keys:

  ```bash
  sudo mkdir -p /etc/secrets/initrd
  sudo ssh-keygen -t ed25519 -N "" -f /etc/secrets/initrd/ssh_host_ed25519_key
  ```

</details>

<details>
  <summary>Darwin Setups</summary>

- First, clone this repository to your macOS system

  ```bash
  git clone <this-repo>
  cd dotfiles.nix
  ```

- Then, set up nix and nix-darwin on your macOS system (if you haven't already)

    ```sh
    NIX_VERSION="25.11" #~ or your desired Nix version like "25.05"
    curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
    
    # relogin or restart your terminal session to have nix command available
    sudo nix-channel --add https://nixos.org/channels/nixos-${NIX_VERSION} nixpkgs
    sudo nix-channel --add https://github.com/nix-darwin/nix-darwin/archive/nix-darwin-${NIX_VERSION}.tar.gz darwin
    sudo nix-channel --update
    nix-build '<darwin>' -A darwin-rebuild
    ```

- Enable flake support in Nix

    ```sh
    echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf
    ```

- Then, set up user and system configurations

  - For user configuration, change the username in the [users/](./users/) and hosts/YOUR_CONFIG/home directory
  - For system configuration, change the [hosts/](./hosts/) directory

- After that, you can switch the configuration like below:

  ```bash
  sudo darwin-rebuild switch --flake .#macbook-m3-air-darwin-work
  ```

</details>

<details>
  <summary>Home Manager only Setups</summary>

- First, set up some packages on your system. (I'm using Fedora, so you can use this command to install them)

  ```bash
  sudo dnf install git curl fish swaylock mate-polkit
  ```

  - We need to install `swaylock`, `mate-polkit` and `fish` using the distribution's own package manager. Because the home-manager is not compatible with pam-locking. If you use another distribution, you can install it with your package manager.

- Set up Nix Package Manager on your system (if you haven't already or you don't have NixOS installed)

    ```sh
    NIX_VERSION="25.11" #~ or your desired Nix version like "25.05"
    curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
    nix-channel --add https://nixos.org/channels/nixos-${NIX_VERSION} nixpkgs
    nix-channel --add https://github.com/nix-community/home-manager/archive/release-${NIX_VERSION}.tar.gz home-manager
    nix-channel --update
    nix-shell '<home-manager>' -A install
    ```

- Enable flake support in Nix

    ```sh
    echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf
    ```

- Switch this flake

    ```sh
    home-manager switch --no-out-link --flake github:mt190502/dotfiles.nix#<hostname>
    ```

    Note: You must change the username in the corresponding `hosts/<hostname>/home/` directory.

</details>

<details>
  <summary>OpenWrt Images</summary>

- Hosts with `platform = "openwrt"` are built into firmware images on `x86_64-linux` by [lib/openwrt.nix](./lib/openwrt.nix), which documents every option. In `hosts/YOUR_CONFIG/`:
  - `config.nix` sets the device `profile` (plus optional `release`, or `target`/`variant` when a profile matches several), extra `packages`, `disabledServices`, the `sshKeys` users from `users/keys.nix` and the `deployHost` used by `--dry-run`/`--deploy`. `extraFiles` lists trees copied into the image: names from `packages/`, derivations, or functions of `{ pkgs, arch }`. A `config.nix` written as `{ inputs, ... }: { ... }` can use flake inputs there, as `openwrt-190502` does for [flowmon](https://github.com/mt190502/openwrt-flowmon) (`flowmon.lib.openwrtPackages` and `flowmon.lib.openwrtFiles`).
  - `uci/<package>.nix` lists the sections of `/etc/config/<package>` as Nix attrsets, rendered by `lib/uci.nix` (`_type`, optional `_name`, lists become `list` entries).
  - `files/` holds other plain files for the image, and `secrets/` holds sops-encrypted files at their image path (the `.sops.yaml` rule for `hosts/*/secrets` applies). All three directories are optional; a host without `secrets/` also builds with plain `nix build .#YOUR_CONFIG`.

- Build the image with an age key that can decrypt `secrets/` (defaults to `/etc/sops/age/keys.txt`). Options go after `--`; others are passed to `nix build`:

  ```bash
  export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
  nix run .#openwrt-190502              # --build: image in ./result
  nix run .#openwrt-190502 -- --dry-run # copy to deployHost, check sha256 and sysupgrade -T, no flash
  nix run .#openwrt-190502 -- --deploy  # same, then confirm and sysupgrade keeping settings
  ```

  If the build fails with a `hash mismatch` because downloads.openwrt.org regenerated a package index after the last upstream hash update, the app refreshes only this host's release and target in a local clone of the `flake.lock` revision (`$OPENWRT_IMAGEBUILDER_DIR/YOUR_CONFIG`, default `~/.cache/openwrt-imagebuilder/YOUR_CONFIG`) and retries with `--override-input` (a `git+file` URL, so unchanged hashes reuse the cached build). Pass `--override-input openwrt-imagebuilder ...` yourself to skip that.

  The decrypted secrets are copied into the Nix store and the image, so do not push them to a binary cache, and remove them with `nix store delete` after flashing.

- Edit a secret with `sops hosts/openwrt-190502/secrets/etc/config/wireless`.

</details>

## Credits

- [Kranzes](https://github.com/Kranzes) - Initial config structure
- [Kreato](https://github.com/kreatoo) - For helps and inspiration
- [usdogu](https://github.com/usdogu) - Support and inspiration
- [Valentinus](https://github.com/valeninki) - For helps and inspiration
- [yomaq](https://github.com/yomaq) - Module system inspiration
