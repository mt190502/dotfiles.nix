# /etc/config/dropbear, rendered by lib/uci.nix
[
  {
    _type = "dropbear";
    _name = "main";
    PasswordAuth = "off";
    Port = "22";
    Interface = "lan";
    # Host keys dropbear serves; only the files listed here are loaded.
    keyfile = [
      "/etc/dropbear/dropbear_ed25519_host_key"
      "/etc/dropbear/dropbear_ecdsa_host_key"
      "/etc/dropbear/dropbear_rsa_host_key"
    ];
  }
]
