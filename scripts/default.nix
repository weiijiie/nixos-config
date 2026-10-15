{ pkgs }:
{
  nix-rebuild = pkgs.writeShellApplication {
    name = "nix-rebuild";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      FLAKE="$HOME/nixos-config"

      if [ ! -d "$FLAKE" ]; then
        echo "error: $FLAKE not found. clone the repo there first." >&2
        exit 1
      fi

      HOST="$(uname -n)"
      HOST="''${HOST%%.*}"
      USER_NAME="$(id -un)"

      if [ -e /etc/NIXOS ]; then
        exec sudo nixos-rebuild switch --flake "$FLAKE#$HOST" "$@"
      elif [ "$(uname -s)" = "Darwin" ]; then
        exec sudo darwin-rebuild switch --flake "$FLAKE#$HOST" "$@"
      else
        exec home-manager switch --flake "$FLAKE#$USER_NAME@$HOST" "$@"
      fi
    '';
  };

  karabiner-diff = pkgs.writeShellApplication {
    name = "karabiner-diff";
    runtimeInputs = with pkgs; [
      jq
      diffutils
    ];
    text = ''
      FLAKE="$HOME/nixos-config"
      LIVE="$HOME/.config/karabiner/karabiner.json"
      MANAGED="$FLAKE/dotfiles/karabiner.json"

      if [ ! -f "$LIVE" ]; then
        echo "error: $LIVE not found" >&2
        exit 1
      fi

      if [ ! -f "$MANAGED" ]; then
        echo "error: $MANAGED not found" >&2
        exit 1
      fi

      # Normalize both through jq for consistent formatting
      LIVE_NORMALIZED=$(jq --sort-keys . "$LIVE")
      MANAGED_NORMALIZED=$(jq --sort-keys . "$MANAGED")

      if diff <(echo "$LIVE_NORMALIZED") <(echo "$MANAGED_NORMALIZED"); then
        echo "karabiner configs are identical"
      else
        echo ""
        echo "live config (left) differs from nix-managed config (right)"
      fi
    '';
  };
}
