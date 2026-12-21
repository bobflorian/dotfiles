if status is-interactive
    # Commands to run in interactive sessions can go here

    # Suppress nvm prefix warning (project .npmrc has devcontainer prefix)
    set -gx NVM_SUPPRESS_PREFIX_CHECK true

    # Linux installs starship/zoxide to ~/.local/bin; macOS gets them from Homebrew
    fish_add_path -g ~/.local/bin

    # Use Starship prompt (replaces Tide)
    if type -q starship
        starship init fish | source
    end

    # Zoxide (smarter cd - use 'z dirname')
    if type -q zoxide
        zoxide init fish | source
    end

    # Abbreviations (expand as you type)
    abbr -a g git
    abbr -a dc 'docker compose'
    abbr -a py python
    abbr -a pm 'python manage.py'
    abbr -a pmt 'python manage.py test'
    abbr -a pmr 'python manage.py runserver'
    abbr -a pms 'python manage.py shell'
    abbr -a pmm 'python manage.py makemigrations'
    abbr -a jl 'just --list'
    abbr -a jr 'just'
end

if type -q direnv
    direnv hook fish | source
end


alias ll 'ls -lah'
alias pcr 'pre-commit run --all-files'
alias gsp 'git add --all && git commit -m "save" && git push origin (__git.current_branch) --set-upstream'
alias click 'google-chrome --profile-directory="Profile 1" "https://www.gmail.com" "https://app.clickup.com/14112154/v/l/dencu-4527"'


# Quick status with branch comparison
function gs
    # Show short status
    git status -sb
    echo ""

    # Get the main branch (tries to detect main vs master)
    set main_branch (git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
    if test -z "$main_branch"
        set main_branch "main"  # fallback
    end

    # Show branch comparison if not on main
    set current_branch (git branch --show-current)
    if test "$current_branch" != "$main_branch"
        echo "📊 Branch comparison with $main_branch:"
        set -l counts (git rev-list --left-right --count origin/$main_branch...HEAD 2>/dev/null)
        if test -n "$counts"
            echo $counts | read behind ahead
            echo "  • $behind commits behind $main_branch"
            echo "  • $ahead commits ahead of $main_branch"
        end
    end
end

# Sync current branch with main (no force push!)
function sync
    set current_branch (git branch --show-current)

    # Detect main branch
    set main_branch (git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
    if test -z "$main_branch"
        # Try common defaults
        if git show-ref --verify --quiet refs/remotes/origin/main
            set main_branch "main"
        else if git show-ref --verify --quiet refs/remotes/origin/master
            set main_branch "master"
        else
            echo "❌ Can't detect main branch. Using 'main'"
            set main_branch "main"
        end
    end

    echo "📥 Syncing $current_branch with $main_branch..."

    # Stash any uncommitted changes, including untracked files. Compare the
    # stash ref before and after so we only ever pop a stash this run created.
    set -l stash_ref ""
    if test -n "$(git status --porcelain)"
        echo "💾 Stashing uncommitted changes..."
        set -l stash_before (git rev-parse -q --verify refs/stash)
        git stash push -u -m "sync-stash-$(date '+%Y%m%d-%H%M%S')"
        set -l stash_after (git rev-parse -q --verify refs/stash)
        if test -n "$stash_after"; and test "$stash_after" != "$stash_before"
            set stash_ref $stash_after
        end
    end

    # Do the sync
    git checkout $main_branch
    git pull origin $main_branch
    git checkout $current_branch
    git merge $main_branch

    if test $status -eq 0
        git push origin $current_branch
        echo "✅ Synced and pushed!"

        # Restore the stash this run created, if any
        if test -n "$stash_ref"
            echo "📦 Restoring stashed changes..."
            _sync_pop_stash $stash_ref
        end
    else
        echo "⚠️  Conflicts detected! Resolve them, then run:"
        echo "    git add ."
        echo "    git commit"
        echo "    git push"
        if test -n "$stash_ref"
            echo ""
            echo "📦 Your changes are stashed as $stash_ref. After resolving conflicts, run:"
            echo "    _sync_pop_stash $stash_ref"
        end
    end
end

# Pop the stash entry whose commit is $argv[1] (not just stash@{0})
function _sync_pop_stash
    set -l entry (git stash list --format='%H %gd' | string match -r -g "^$argv[1] (\S+)\$")
    if test -z "$entry"
        echo "⚠️  Stash $argv[1] not found; leaving stashes untouched"
        return 1
    end
    git stash pop $entry
end

# Quick WIP commit and push
function wip
    # Build commit message
    if test (count $argv) -gt 0
        set message "WIP: $argv"
    else
        set message "WIP"
    end

    # Add and commit
    git add .
    git commit -m "$message"

    # Push to current branch
    set current_branch (git branch --show-current)
    git push origin $current_branch
    echo "✅ Pushed to $current_branch: $message"
end

# Save with a proper commit message
function save
    if test (count $argv) -eq 0
        echo "❌ Please provide a commit message:"
        echo "   save 'your message here'"
        return 1
    end

    git add -A
    git commit -m "$argv"
    git push origin (git branch --show-current)
    echo "✅ Saved and pushed: $argv"
end

# Get fresh - pull latest and sync with main
function fresh
    set current_branch (git branch --show-current)
    echo "🔄 Getting fresh on $current_branch..."

    # First pull current branch
    git pull origin $current_branch

    # Then sync with main
    sync
end

# Morning routine - start your day right
function morning
    echo "☕ Good morning! Let's freshen up your workspace..."
    echo ""

    # Fetch everything
    git fetch --all --prune

    # Pull current branch
    set current_branch (git branch --show-current)
    git pull origin $current_branch

    # Sync with main
    sync

    echo ""
    echo "📋 Current status:"
    gs
end

# End of day - save everything
function eod
    set current_branch (git branch --show-current)

    # Check for uncommitted changes
    set changes (git status --porcelain)
    if test -n "$changes"
        echo "💾 Saving uncommitted work..."
        git add -A
        git commit -m "End of day checkpoint - $(date '+%Y-%m-%d')"
        git push origin $current_branch
    else
        echo "✨ No uncommitted changes"
    end

    echo ""
    gs
    echo ""
    echo "👋 All done! Have a great evening!"
end

# Create a new feature branch
function feature
    if test (count $argv) -eq 0
        echo "❌ Please provide a feature name:"
        echo "   feature my-cool-feature"
        return 1
    end

    set branch_name "feature/$argv[1]"
    git checkout -b $branch_name
    git push -u origin $branch_name
    echo "✅ Created and pushed $branch_name"
end

# Create a new bugfix branch
function bugfix
    if test (count $argv) -eq 0
        echo "❌ Please provide a bugfix name:"
        echo "   bugfix fix-login-issue"
        return 1
    end

    set branch_name "bugfix/$argv[1]"
    git checkout -b $branch_name
    git push -u origin $branch_name
    echo "✅ Created and pushed $branch_name"
end

# Switch to a branch (with auto-pull)
function workon
    if test (count $argv) -eq 0
        echo "❌ Please provide a branch name:"
        echo "   workon feature/my-feature"
        echo "   workon my-feature  (auto-searches for matching branch)"
        return 1
    end

    set target_branch $argv[1]

    # Fetch latest
    git fetch origin

    # If branch doesn't exist locally, try to find it
    if not git show-ref --verify --quiet refs/heads/$target_branch
        # Search for branches containing this name
        set matching_branches (git branch -r | grep -i $target_branch | sed 's/origin\///' | string trim)

        if test (count $matching_branches) -eq 1
            set target_branch $matching_branches[1]
            echo "📍 Found branch: $target_branch"
        else if test (count $matching_branches) -gt 1
            echo "🔍 Multiple branches found:"
            for branch in $matching_branches
                echo "   • $branch"
            end
            echo "Please be more specific"
            return 1
        else
            echo "❌ No branch found matching: $target_branch"
            return 1
        end
    end

    # Check if branch exists locally
    if git show-ref --verify --quiet refs/heads/$target_branch
        git checkout $target_branch
        git pull origin $target_branch
    else
        # Create local branch from remote
        git checkout -b $target_branch origin/$target_branch
    end

    echo "✅ Ready to work on $target_branch"
    echo ""
    gs
end

# Undo last commit (keeping changes)
function uncommit
    git reset --soft HEAD~1
    echo "✅ Undid last commit (changes preserved)"
end

# Show recent branches
function recent
    echo "🌿 Recent branches:"
    git for-each-ref --count=10 --sort=-committerdate refs/heads/ --format='%(refname:short) %(committerdate:relative)' | column -t
end

# Clean up merged branches
function cleanup
    # Detect main branch
    set main_branch (git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's@^refs/remotes/origin/@@')
    if test -z "$main_branch"
        set main_branch "main"
    end

    echo "🧹 Cleaning up branches merged to $main_branch..."

    # Delete local merged branches
    git branch --merged $main_branch | grep -v -E "(^\*|$main_branch|master|main|develop)" | xargs -n 1 git branch -d 2>/dev/null

    # Show remote branches that can be deleted
    echo ""
    echo "📍 Remote branches that might be deletable:"
    git branch -r --merged $main_branch | grep -v -E "($main_branch|master|main|develop|HEAD)" | sed 's/origin\///'
    echo ""
    echo "To delete remote branches, run:"
    echo "   git push origin --delete branch-name"
end

# Quick commit with conventional commit format
function commit
    if test (count $argv) -eq 0
        echo "📝 Commit types: feat, fix, docs, style, refactor, test, chore"
        echo "Usage: commit feat 'add new feature'"
        return 1
    end

    set commit_type $argv[1]
    set commit_msg $argv[2..-1]

    git add -A
    git commit -m "$commit_type: $commit_msg"
    git push origin (git branch --show-current)
    echo "✅ Committed: $commit_type: $commit_msg"
end

# Show pretty git log
function glog
    git log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit -20
end

# Quick amend last commit
function amend
    if test (count $argv) -gt 0
        # Amend with new message
        git commit --amend -m "$argv"
        echo "✅ Amended commit message"
    else
        # Just amend files
        git add -A
        git commit --amend --no-edit
        echo "✅ Amended commit with new changes"
    end

    echo "⚠️  Note: You'll need to push with: git push --force-with-lease"
    echo "   Or if you haven't pushed yet, just: git push"
end

# Show help for all git functions
function ghelp
    echo "🎯 Git Workflow Commands:"
    echo ""
    echo "  📝 Daily Workflow:"
    echo "    morning       - Start your day (fetch, pull, sync)"
    echo "    sync          - Sync current branch with main"
    echo "    fresh         - Pull latest and sync"
    echo "    wip [msg]     - Quick WIP commit and push"
    echo "    save 'msg'    - Proper commit and push"
    echo "    eod           - End of day checkpoint"
    echo ""
    echo "  🌿 Branches:"
    echo "    feature name  - Create feature/name branch"
    echo "    bugfix name   - Create bugfix/name branch"
    echo "    workon name   - Switch to branch (auto-pull)"
    echo "    recent        - Show recent branches"
    echo "    cleanup       - Remove merged branches"
    echo ""
    echo "  📊 Status:"
    echo "    gs            - Git status with branch info"
    echo "    glog          - Pretty git log"
    echo ""
    echo "  ✏️  Commits:"
    echo "    commit type 'msg' - Conventional commit"
    echo "    amend [msg]   - Amend last commit"
    echo "    uncommit      - Undo last commit (keep changes)"
    echo ""
    echo "  💡 Tips:"
    echo "    • sync regularly to avoid conflicts"
    echo "    • Use wip for quick saves between computers"
    echo "    • Run morning to start fresh each day"
end



# Generated for envman. Do not edit.
test -s ~/.config/envman/load.fish; and source ~/.config/envman/load.fish

# Zenith Mode Switcher
fish_add_path "$HOME/bin"

# Convenient aliases
alias zdev 'zenith-dev-mode.sh'
alias zprod 'zenith-prod-mode.sh'
alias zstatus 'zenith-mode-status.sh'
fish_add_path ~/.npm-global/bin
fish_add_path /usr/local/go/bin
