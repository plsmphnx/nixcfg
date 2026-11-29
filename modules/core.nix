{ config, flakes, host, lib, outputs, packages, pkgs, user, ... }: let
  self = packages.${pkgs.stdenv.hostPlatform.system};
in {
  imports = with outputs.nixosModules.library; [ environment systemd ];

  networking.hostName = host;

  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "ca-derivations"
        "cgroups"
        "flakes"
        "nix-command"
      ];
      flake-registry = "";
      trusted-users = [ "@wheel" ];
      use-cgroups = true;
      substituters = [
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
      nix-path = lib.mapAttrsToList (name: flake: "${name}=${flake}") flakes;
    };
    registry = lib.mapAttrs (_: flake: { inherit flake; }) flakes;
  };
  nixpkgs.config.allowUnfree = true;
  system.stateVersion = config.system.nixos.release;

  virtualisation.podman.enable = true;
  systemd = {
    coredump.settings.Coredump.Storage = "journal";
    services."user@".after = [ "bin.mount" "usr-bin.mount" ];
    tmpfiles.settings.usr = {
      "/usr/lib".L.argument = "/run/current-system/sw/lib";
      "/usr/share".L.argument = "/run/current-system/sw/share";
    };
    umask = "027";
    user.env.PATH = lib.mkBefore
      "/run/wrappers/bin:/run/current-system/sw/bin:%h/.nix-profile/bin:%h/.local/bin";
  };

  environment = with pkgs; with self; {
    alias = {
      jq = lib.getExe jaq;
      sh = lib.getExe dash;
      wget = lib.getExe' curl "wcurl";
    };
    share = {
      fzf-tab = zsh-fzf-tab;
      zsh-syntax-highlighting = zsh-syntax-highlighting;
    };
    systemPackages = [
      # core
      file
      gcc
      git
      glib
      gnumake
      whois

      # tool
      ffmpeg-headless
      libqalculate
      os
      ouch
      pass

      # term
      bat
      btop
      fzf
      rgrc
      tmux
      zsh-completions

      # edit
      delta
      fd
      lazygit
      nvim
      ripgrep
    ];
  };

  programs = {
    gnupg.agent.enable = true;
    nano.nanorc = ''
      include "${self.nanorc}/share/*.nanorc"
    '';
    nix-ld.enable = true;
    zsh.enable = true;
  };

  services = {
    envfs.enable = true;
    gvfs = {
      enable = true;
      package = pkgs.gvfs;
    };
    journald.settings.Journal.MaxLevelStore = "notice";
  };

  users = {
    users.${user} = {
      isNormalUser = true;
      uid = 1000;
      group = user;
      extraGroups = [ "audio" "video" "wheel" ];
      homeMode = "750";
      shell = pkgs.zsh;
    };
    groups.${user}.gid = config.users.users.${user}.uid;
  };

  security.sudo.execWheelOnly = true;
}
