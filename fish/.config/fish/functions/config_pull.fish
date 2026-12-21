function config_pull --description 'Pull latest Fish config and update plugins'
    # ~/.config/fish is a symlink into the repo (see install.sh), so a pull
    # updates the live config directly.
    set -l repo (git -C (path resolve $__fish_config_dir) rev-parse --show-toplevel 2>/dev/null)
    if test -z "$repo"
        echo "❌ ~/.config/fish is not inside a git repo. Run install.sh first."
        return 1
    end
    git -C $repo pull --ff-only; or return

    # Install Fisher if missing, then sync plugins to fish_plugins
    if not functions -q fisher
        echo "Installing Fisher plugin manager..."
        curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
    end
    fisher update
end
