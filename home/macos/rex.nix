{ ... }:
{
  # Rex for Mac keeps its settings in user defaults. Activation merges these
  # keys into the domain, so settings changed in the app's UI survive.
  targets.darwin.defaults."com.superlogical.rex" = {
    "Workspace.terminalFontName" = "CaskaydiaCove Nerd Font Mono";
    "Workspace.terminalFontPointSize" = 13.5;
  };

  # The app's bundled server reads this file, and the app runs its actions for
  # remote hosts' sessions too. Apply edits with `rex config reload`.
  xdg.configFile."rex/init.lua".source = ../../dotfiles/rex/init.lua;

  # The rex CLI ships inside the app bundle and Rex exports its location only
  # to its own terminals, so outside Rex this is a no-op.
  programs.zsh.initContent = ''
    if [ -n "$REX_BIN_DIR" ]; then
      export PATH="$REX_BIN_DIR:$PATH"
    fi
  '';
}
