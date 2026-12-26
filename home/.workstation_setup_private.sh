#!/bin/zsh
# shellcheck disable=SC1071 # zsh script; shellcheck cannot parse zsh
LOG3=/var/tmp/workstation_setup_private_$(date +%Y-%m-%d-%H:%M:%S).log
(
  # the purpose of this script is to house all macos workstation customizations requiring access to dotfiles_private
  export PATH="${HOME}/.local/share/mise/shims:${PATH}"
  echo "first, check that we are authenticated to password manager."
  op vault list > /dev/null || { echo "Not logged into password manager; quitting"; exit 1; }

  # private repos are cloned over HTTPS with gh's browser login (no SSH keys). Point git at gh for
  # this first clone; the private .gitconfig linked below has the same helper.
  # (not `gh auth setup-git`: it writes gh's versioned mise path, which breaks on the next upgrade;
  # the shim path is stable and works where PATH lacks mise, e.g. inside `brew update`)
  gh auth status > /dev/null 2>&1 || gh auth login --web --git-protocol https --scopes project
  git config --global --replace-all credential.https://github.com.helper ''
  git config --global --add credential.https://github.com.helper '!~/.local/share/mise/shims/gh auth git-credential'
  private_repos="https://github.com/kr3cj/dotfiles_private.git"
  for private_repo in ${private_repos}; do
    source "${HOME}/.homesick/repos/homeshick/homeshick.sh"
    # match the repo name, so a castle first cloned over SSH also counts as present
    if homeshick list | grep -q "$(basename ${private_repo} .git)"; then
      # must trim long git URIs to just repo name
      homeshick --batch pull "$(echo "${private_repo/*\//}" | sed -e "s/\.git$//")"
    else
      homeshick --batch clone ${private_repo}
    fi
    homeshick --force link
  done

  # just linked above; sets MISE_ENV on a work laptop so mise also installs its work-only tools
  source ~/.base_homeshick_vars
  # private mise tools (github: backend) get gh's token via github.credential_command in mise's config
  mise install
  # heptio-authenticator-aws, aws-iam-authenticator, kubesec, minikube, python, ruby, trerraform, terragrunt, vault

  # kubectl/krew and helm are work-only mise tools, installed just above when MISE_ENV=work
  if ${IS_WORK_MACHINE:-false}; then
    # install krew plugins for kubectl
    krew index add surajincloud git@github.com:surajincloud/krew-index.git
    krew search eks
    for krew_plugin in get-all surajincloud/kubectl-eks; do
      krew install ${krew_plugin}
    done
    mise reshim krew

    # install helm plugin for Visual Studio Code
    # manually add mise pat
    for plugin1 in \
     lrills/helm-unittest \
     databus23/helm-diff \
     aslafy-z/helm-git ; do
       ~/.local/share/mise/shims/helm plugin install --verify=false https://github.com/${plugin1}
    done

    # steampipe plugins named in the private castle's config (linked above); a bare
    # `plugin install` errors "No connections or plugins configured" when none are installed yet
    steampipe plugin install --progress=false $(grep -hoE '^ *plugin *= *"[^"]+"' ~/.steampipe/config/*.spc 2> /dev/null | cut -d'"' -f2 | sort -u)
  fi

  # load cronjobs, I mean launchd
  mkdir -p ~/Library/LaunchAgents
  # modern launchctl: enable (old `load -w`), then bootstrap; bootout first so a re-run reloads cleanly
  for agent1 in workstation_update create_socks_proxy; do
    launchctl enable "gui/$(id -u)/${agent1}.plist"
    launchctl bootout "gui/$(id -u)/${agent1}.plist" 2> /dev/null || true
    launchctl bootstrap "gui/$(id -u)" ~/Library/LaunchAgents/${agent1}.plist
  done

  # mas is a CLI for AppStore installs/updates
  if [[ ${GHA_CI_RUN} != true ]]; then
    echo "Prepare to sign into \"App Store.app\" manually..."
    op item get Apple --field password --reveal | pbcopy
    # mas signin apple@${CUSTOM_HOME_DOMAIN} # disabled on macos 10.15.x+
    open -a "App Store"

    # Alfred v1.2 :( ; moved to brew cask installs below
    # mas install 405843582
    # Xcode
    # mas install 497799835
    # CopyClip
    mas install 595191960
    # Microsoft Remote Desktop 10.x
    mas install 1295203466
    # Magnet
    mas install 441258766
    # manual
    echo "give magnet accessibility privileges in system prefs, sec and privacy, privacy tab"
  fi
  # TODO: Create Dock shortcut to "/System/Library/CoreServices/Screen Sharing.app"


  if [[ ${GHA_CI_RUN} != true ]]; then
    # iterm2 loads its settings from the private castle and saves changes back automatically (2);
    # iTerm2 overwrites these if it is running, so run setup from Terminal.app
    defaults write com.googlecode.iterm2 PrefsCustomFolder -string \
      "${HOME}/.homesick/repos/dotfiles_private/iterm2"
    defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
    defaults write com.googlecode.iterm2 NoSyncNeverRemindPrefsChangesLostForFile -bool true
    defaults write com.googlecode.iterm2 NoSyncNeverRemindPrefsChangesLostForFile_selection -int 2

    # install java; TODO: move to work_setup.sh
    # brew tap homebrew/cask-versions
    # brew cask install java11
    # setup build system credentials; TODO: cache username/password?
    # $(brew --prefix docker)/bin/docker login ${CUSTOM_WORK_JFROG_SUBDOMAIN}.jfrog.io

    ### general macos customizations ###
    # FIX: second, load customizations https://github.com/mathiasbynens/dotfiles/blob/master/.macos
    # zsh ~/.macos_sane_defaults
    # Disable user interface sounds (screenshots, emptying trash)
    # defaults write com.apple.systemsound "com.apple.sound.uiaudio.enabled" -int 0
    # Finder empties trash items older than 30 days, so no script needs Full Disk Access for it
    defaults write com.apple.finder FXRemoveOldTrashItems -bool true
    # show hidden files in Finder
    defaults write com.apple.finder AppleShowAllFiles -bool true
    killall Finder
  fi

  if [[ ${GHA_CI_RUN} != true ]]; then
    # Run python code to checkout all repositories
    cd ~/build
    # git clone asottile/all-repos
    # cd all-repos
  fi

  # import opencode agents from symlinked github.com/wshobson/agents/ (only if both are installed)
  if hash opencode 2> /dev/null && [[ -d ~/build/github/agents ]]; then
    mkdir -p ~/.config/opencode/agent
    for agent1 in \
     cloud-infrastructure/agents/terraform-specialist.md \
     cloud-infrastructure/agents/kubernetes-architect.md \
     cloud-infrastructure/agents/cloud-architect.md \
     shell-scripting/agents/bash-pro.md \
     systems-programming/agents/golang-pro.md \
     ; do
      ln -sf ~/build/github/agents/plugins/${agent1} \
       ~/.config/opencode/agent/
    done
  fi

  # close out logging
) 2>&1 | tee -a ${LOG3}

echo "Checking for and running \"~/.work_setup.sh\"."
[[ -x ~/.work_setup.sh ]] && ~/.work_setup.sh
