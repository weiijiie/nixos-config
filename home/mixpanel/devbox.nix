# disable some of the config because it has already been
# configured in the devbox during provisioning
{
  config,
  inputs,
  outputs,
  lib,
  pkgs,
  ...
}:
let
  # Every devbox `claude` resolves here, ahead of the raw binary in
  # ~/.local/bin. Subcommands reject session flags, so they get none.
  claudeLauncher = pkgs.writeShellScriptBin "claude" ''
    case "''${1:-}" in
      agents|auth|doctor|install|mcp|plugin|plugins|setup-token|update|upgrade|rc|remote-control|auto-mode)
        exec "$HOME/.local/bin/claude" "$@"
        ;;
    esac
    if [ -d "$HOME/claude-sandbox" ]; then
      # --add-dir takes a list; the = form ends it so a prompt stays a prompt.
      set -- --add-dir="$HOME/claude-sandbox" "$@"
    fi
    exec ${config.programs.claude-code.finalPackage}/bin/claude "$@"
  '';

  # Runs the profile's zsh, or the system bash when that zsh is gone. Login
  # programs mark a login with a dash before the shell's name, which a script's
  # interpreter never sees, so a call with no arguments counts as a login.
  loginShellScript = pkgs.writeText "login-shell" ''
    #!/bin/bash
    zsh=${config.home.profileDirectory}/bin/zsh
    if [ -x "$zsh" ]; then
      if [ $# -eq 0 ]; then exec -a -zsh "$zsh"; fi
      exec "$zsh" "$@"
    fi
    export SHELL=/bin/bash
    if [ $# -eq 0 ]; then exec -a -bash /bin/bash; fi
    exec /bin/bash "$@"
  '';
in
{
  imports = [
    ../common.nix
    inputs.rex.homeManagerModules.default
  ];

  basePackages =
    (with pkgs; [
      manix
      tree
      yq-go
      tokei
      tldr
      bottom
      bazel-buildtools
      delve
      nixd
      nixfmt
      cachix
      custom.claude-code-transcripts
      ast-grep
      mdcat
      jujutsu
    ])
    ++ [
      outputs.packages.${pkgs.stdenv.hostPlatform.system}.nvim
      pkgs.llm-agents.rtk
    ]
    ++ (builtins.attrValues pkgs.scripts);

  programs.ssh.enable = lib.mkForce false;
  programs.go.enable = lib.mkForce false;

  # Claude Code is pre-installed on devbox. Override the package to a simple
  # passthrough to the native binary. The HM module wraps this in a launcher
  # that passes --plugin-dir, which is how the declared MCP servers reach it.
  programs.claude-code.package = lib.mkForce (
    pkgs.writeShellScriptBin "claude" ''
      exec "$HOME/.local/bin/claude" "$@"
    ''
  );

  # The github plugin already serves this endpoint here, authenticating with the
  # PAT analytics/.shellenv exports. Declaring it again would double the toolset.
  programs.claude-code.mcpServers = lib.mkForce (
    builtins.removeAttrs config.claudeCodeConfig.mcpServers [ "github" ]
  );

  programs.git.ignores = [ "/go/.editorconfig" ];

  # No services.rex: lingering is off on this box, so a user service would
  # stop at the last logout. The server the first `rex` command starts stays
  # in that login session instead, and logind leaves it running.
  programs.rex.enable = true;
  # ~/.ssh/config is provisioned, not home-manager's, so there is nowhere to
  # include the guard.
  programs.rex.sshGuard = false;
  # A client connecting over SSH runs `rex` through a non-interactive shell,
  # whose PATH lacks the nix profile; Rex also looks in ~/.local/bin.
  home.file.".local/bin/rex".source = lib.getExe config.programs.rex.package;

  # Login shells (SSH, every new Rex terminal) run the passwd shell, which only
  # root can change; sudo needs no password on a devbox. The passwd shell is a
  # copied file run by the system bash, so a broken nix profile degrades logins
  # to bash instead of locking the account out.
  home.activation.setLoginShell = lib.hm.dag.entryAfter [ "installPackages" ] ''
    loginShell=${config.home.homeDirectory}/.local/libexec/login-shell
    run install -D -m 0755 ${loginShellScript} "$loginShell"
    if [ "$(/usr/bin/getent passwd ${config.home.username} | cut -d: -f7)" != "$loginShell" ]; then
      run /usr/bin/sudo -n /usr/sbin/usermod -s "$loginShell" ${config.home.username} \
        || warnEcho "Could not set the login shell to $loginShell."
    fi
  '';

  # The sandbox is a working copy, so a switch clones it once and never
  # touches it after. A failed clone (gh not logged in yet) only warns.
  home.activation.cloneClaudeSandbox = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/claude-sandbox" ]; then
      run ${pkgs.git}/bin/git clone https://github.com/weijie-mxpl/claude-sandbox.git "$HOME/claude-sandbox" \
        || warnEcho "Could not clone claude-sandbox; run 'gh auth login' and switch again."
    fi
  '';

  # fff-mcp spawns one stdio server per `claude` process and does not exit when
  # its parent dies during headless/eval runs — the orphan (reparented to init)
  # keeps a 250ms filesystem watcher alive and, in a large repo, grows an
  # unbounded in-memory file cache. Left unchecked they accumulate until they
  # exhaust RAM. Reap any fff-mcp whose parent is gone.
  systemd.user.services.fff-mcp-reaper = {
    Unit.Description = "Reap orphaned fff-mcp processes (parent claude exited)";
    Service = {
      Type = "oneshot";
      ExecStart = toString (
        pkgs.writeShellScript "fff-mcp-reaper" ''
          set -u
          for pid in $(${pkgs.procps}/bin/pgrep -x fff-mcp); do
            set -- $(${pkgs.procps}/bin/ps -o ppid=,etimes= -p "$pid" 2>/dev/null)
            # PPID 1 means the process was reparented to init: its claude is dead.
            [ "''${1:-}" = "1" ] || continue
            # Skip freshly forked procs still in the parent-to-init reparent window.
            [ "''${2:-0}" -ge 60 ] || continue
            kill "$pid" 2>/dev/null || true
          done
        ''
      );
    };
  };

  systemd.user.timers.fff-mcp-reaper = {
    Unit.Description = "Periodically reap orphaned fff-mcp processes";
    Timer = {
      OnBootSec = "2min";
      OnUnitActiveSec = "2min";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  programs.zsh = {
    initContent = lib.mkAfter ''
      # devbox setup
      source ~/.gcpdevbox
      source ~/analytics/google-cloud/scripts/kube.sh

      # Codex's github MCP server reads its bearer from this var; it cannot use
      # OAuth. analytics/.shellenv, sourced from .zshenv, has already pulled the
      # same gh token out of hosts.yml, so only a box without it pays for `gh`.
      export GITHUB_MCP_TOKEN="''${GITHUB_PERSONAL_ACCESS_TOKEN:-$(gh auth token 2>/dev/null)}"

      function gcloud() {
        if [[ "$1" == "compute" && "$2" == "ssh" ]]; then
            TERM=xterm-256color command gcloud "$@"
        else
            command gcloud "$@"
        fi
      }

      # ~/.gcpdevbox puts its own entries ahead of the launcher .zshenv placed
      # first.
      path=(${claudeLauncher}/bin $path)
    '';

    # analytics/.shellenv picks its shell integration by $SHELL, which a zsh
    # started from bash inherits as bash.
    envExtra = lib.mkForce ''
      export SHELL=${config.programs.zsh.package}/bin/zsh
      source $HOME/analytics/.shellenv
      # The system zshrc loads the nix profile only for interactive shells, so
      # `ssh devbox CMD` needs it here. It runs once per shell, which makes the
      # zshrc's later call a no-op.
      if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      fi
      # After .shellenv, which puts ~/.local/bin first, so every zsh,
      # interactive or not, resolves `claude` to the launcher.
      export PATH=${claudeLauncher}/bin:$PATH
    '';

    shellAliases = {
      bat = "${pkgs.bat}/bin/bat";
      shadow = "kubectl get pods --selector role=lqs-shadow -o json | ${pkgs.jq}/bin/jq -r '.items[0].metadata.name'";
      "perfflame.sh" = "~/analytics/tools/marcus/perfflame.sh";
      arb = "~/analytics/backend/arb/reader/arb";
    };
  };
}
