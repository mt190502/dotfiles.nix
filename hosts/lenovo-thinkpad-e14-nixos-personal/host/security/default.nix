{
  security = {
    polkit = {
      enable = true;
      enablePkexecWrapper = true;
    };
    pam.services = {
      "login".fprintAuth = false;
      "mate-polkit".enable = true;
      "swaylock".enable = true;
      "passwd".oo7.enable = true;
    };
  };
}
