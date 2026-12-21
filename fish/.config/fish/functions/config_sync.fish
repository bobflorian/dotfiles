function config_sync --description 'Review and push Fish config changes to the dotfiles repo'
    # ~/.config/fish is a symlink into the repo (see install.sh), so edits
    # already live in the working tree: no copying needed.
    set -l repo (git -C (path resolve $__fish_config_dir) rev-parse --show-toplevel 2>/dev/null)
    if test -z "$repo"
        echo "❌ ~/.config/fish is not inside a git repo. Run install.sh from your dotfiles clone first."
        return 1
    end

    set -l changes (git -C $repo status --porcelain)
    if test -z "$changes"
        echo "✨ Nothing to sync"
        return 0
    end

    echo "📋 Changes in $repo:"
    git -C $repo status --short
    echo ""
    echo "⚠️  This repo is PUBLIC. Secrets belong in env.fish or *.secret.fish (git-ignored)."
    read -l -P "Commit and push these changes? [y/N] " answer
    if not string match -qi -- y $answer
        echo "Aborted, nothing committed."
        return 1
    end

    git -C $repo add -A
    and git -C $repo commit -m "Update Fish config: $(date +%Y-%m-%d)"
    and git -C $repo push
end
