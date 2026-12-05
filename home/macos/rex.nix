{ lib, ... }:
{
  # Rex for Mac keeps its settings in user defaults. Activation merges these
  # keys into the domain, so settings changed in the app's UI survive.
  targets.darwin.defaults."com.superlogical.rex" = {
    "Workspace.terminalFontName" = "CaskaydiaCove Nerd Font Mono";
    "Workspace.terminalFontPointSize" = 14.0;
  };

  # The app's bundled server reads this file, and the app runs its actions for
  # remote hosts' sessions too.
  xdg.configFile."rex/init.lua".source = ../../dotfiles/rex/init.lua;

  # The server reads init.lua only at start or on reload, and a reload keeps
  # every session running. It runs after linkGeneration so it reads the new file.
  home.activation.reloadRexConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    rex="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
    if [ -x "$rex" ]; then
      run "$rex" --autostart=false config reload >/dev/null 2>&1 || true
    fi
  '';

  # The rex CLI ships inside the app bundle and Rex exports its location only
  # to its own terminals, so outside Rex this is a no-op.
  programs.zsh.initContent = ''
    if [ -n "$REX_BIN_DIR" ]; then
      export PATH="$REX_BIN_DIR:$PATH"
    fi
  '';
}
