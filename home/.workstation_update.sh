#!/usr/bin/env bash
set +x
LOG=/var/tmp/workstation_update_$(date +%Y-%m-%d-%H:%M:%S).log
(
# the purpose of this script is to update client binaries on an occasional basis
# child of ~/.workstation_setup

# launchd runs this without shell variables; load IS_WORK_MACHINE, MISE_ENV and CUSTOM_* (bash-compatible)
[[ -f ~/.base_homeshick_vars ]] && source ~/.base_homeshick_vars
IS_WORK_MACHINE=${IS_WORK_MACHINE:-false}

# 3rd party package management
# if hash npm 2>/dev/null ; then
#   echo -e "Updating npm..."
#   npm install npm -g
#   npm update -g
# fi
# if hash gem 2>/dev/null && [[ ${GHA_CI_RUN} != true ]]; then
#   echo -e "\nUpdating gems..."
#   ~/.gemrc should prevent ri or rdoc files from being installed
#   sudo gem update --system --conservative --minimal-deps --no-verbose --force
#   sudo gem update --conservative --minimal-deps --no-verbose --force
#   to remove all ri and rdocs of installed gems:
#   sudo rm -vrf $(gem env gemdir)/doc
# fi
# if hash pip 2>/dev/null; then
#   echo -e "\nUpdating pip..."
#   python -m pip install --upgrade pip
#   pip install --upgrade setuptools
#   pip install --upgrade -r <( pip freeze )
#   # for pkg in $(sudo -H pip list --outdated --format=columns | tail -n +3 | awk '{print $1}') ; do
#   #   sudo -H pip install ${pkg} --upgrade
#   # done
#   # pip freeze -local | grep -v '^\-e' | cut -d= -f1 | xargs -n1 pip install -U
# fi
# if hash tmux 2>/dev/null ; then
#   echo -e "\nUpdating tmux plugins..."
#   ~/.tmux/plugins/tpm/bin/update_plugins all
# fi
# if hash gcloud 2>/dev/null && [[ ${GHA_CI_RUN} != true ]]; then
  # echo -e "\nUpdating glcoud..."
  # sudo gcloud components update --quiet
  # find and fix any ownership problems (~/.config/gcloud/logs/ appears to be a common offender)
  # sudo find -x ~/.config/ -user root -exec chown --changes ${LOGNAME} '{}' \;
# fi
# TODO: update chrome extensions (https://github.com/mdamien/chrome-extensions-archive/issues/8)

if [[ $(uname) == "Darwin" ]] ; then
  # must use old style path building since we're in bash
  BREWBIN_PATH="/usr/local/bin/brew"
  [[ "$(uname -m)" == "arm64" ]] && BREWBIN_PATH="/opt/homebrew/bin/brew"
  BASE_PATH="$(${BREWBIN_PATH} --prefix)"
  export PATH="${BASE_PATH}/bin:${BASE_PATH}/sbin:${HOME}/.local/share/mise/shims:${KREW_ROOT:-${HOME}/.krew}/bin:${PATH}"

  # echo -e "\nUpdating vscode extensions..."
  # for ext1 in $(code --list-extensions); do
  #   code --install-extension --force "${ext1}"
  # done
  # cd ~/build/all-repos
  echo -e "Updating stubborn config files to homesick repo"

  echo -e "\nUpdating brew packages..."
  # hack for weird virt-manager dependency (or just remove spice-gtk, virt-manager and virt-viewer)
  # brew uninstall --ignore-dependencies spice-protocol
  # brew only looks for a brew-installed gh; hand it gh's token for this script (private tap formulae)
  HOMEBREW_GITHUB_API_TOKEN=$(gh auth token 2> /dev/null); export HOMEBREW_GITHUB_API_TOKEN
  brew update
  # formulae only: plain `brew upgrade` (and `--cask`) also upgrade casks, bypassing the skip list below
  brew upgrade --formula
  # dont rely on "brew upgrade --cask" to skip auto-updating casks. Loop over each instead
  # brew upgrade --cask
  for cask1 in $(brew outdated --cask --greedy | awk '{print $1}') ; do
    case ${cask1} in
      # alfred|balenaetcher|brave-browser|firefox|gimp|github|iterm2|spotify|visual-studio-code|warp|wireshark)
        # TODO: letting apps update themselves may mistakenly install them to /Applications intead of ~/Applications :(
        # docker|github|iterm2|slack|zoom
      1password|brave-browser|github|spotify|visual-studio-code|wireshark)
        echo "Skipping cask \"${cask1}\" that should auto update itself" ;;
      ${CUSTOM_WORK_DOMAIN_EXTERNAL/.com/}/private/*)
        echo "Upgrade private ${CUSTOM_WORK_DOMAIN_EXTERNAL/.com/} package"
        brew install ${cask1} ;;
      *)
        echo "Upgrading cask \"${cask1}\"..."
        brew upgrade --cask ${cask1} ;;
    esac
  done
  # zsh compinit rejects group-writable completion dirs ("insecure directories")
  chmod g-w "$(brew --prefix)/share"

  # if [[ -e $(brew --prefix)/bin/apm ]] ; then
    # echo -e "\nUpdating atom editor plugins."
    # $(brew --prefix)/bin/apm upgrade --confirm false
  # fi

  if ${IS_WORK_MACHINE}; then # helm and kubectl are work-only mise tools
  echo -e "\nUpdating helm plugins."
  helm_binary="$($(brew --prefix mise)/bin/mise where helm)/$(uname)-$(arch)/helm"
  for hplug in $(${helm_binary} plugin list | grep -v ^NAME | awk '{print $1}') ; do
    ${helm_binary} plugin update ${hplug}
  done
  echo -e "\nUpdating helm repos."
  for repo1 in $(${helm_binary} repo list | grep -v NAME | awk '{print $1}'); do
    ${helm_binary} repo update ${repo1}
  done

  echo -e "\nUpdating kubectl krew plugins."
  (
    # change to home dir to pick up .tool-versions for mise
    cd ~
    # ~/.local/share/mise/shims/kubectl krew system receipts-upgrade
    # mise installs krew as `krew`, not the `kubectl-krew` plugin name, so call it directly
    ~/.local/share/mise/shims/krew upgrade
  )
  fi

  if hash claude 2>/dev/null ; then
    echo -e "\n Updating claude plugins."
    ${IS_WORK_MACHINE} && claude plugin marketplace update ${CUSTOM_WORK_DOMAIN_EXTERNAL/.com}
    # ~/.claude.json must be a real file (Claude resets it when it's a symlink), so it's kept out of
    # the castle's home/ and copied to a versioned backup instead
    echo -e "\nBack up ~/.claude.json to the private repo."
    # the private castle is wherever ~/.base_homeshick_vars links to
    private_castle="${HOME}/$(dirname "$(dirname "$(readlink ~/.base_homeshick_vars)")")"
    [[ -f ~/.claude.json && ! -L ~/.claude.json && -d ${private_castle}/backups ]] && \
      cp -av ~/.claude.json "${private_castle}/backups/claude.json"
    # echo -e "\nUpdating claude code plugins." # managed by a package manager
    # claude_binary="$($(brew --prefix mise)/bin/mise where claude)/$(uname)-$(arch)/claude"
    # for plugin1 in $(claude plugin list --json | jq -r '.[].id') ; do
    #   claude update ${plugin1}
    # done
  fi

  # echo -e "\nUpdating password manager." # done via cask
  # /usr/local/bin/op update

  # trash and Mail downloads aren't touched here: both need Full Disk Access. Finder empties the trash
  # itself (FXRemoveOldTrashItems, set in .workstation_setup_private.sh), and `rm -P` is a no-op on APFS

  # brew cask cleanupb
  brew autoremove
  brew doctor
  brew cleanup -s
  # docker docker-machine docker-compose
  # for problematic_brews in kubernetes-helm ; do
    # brew link ${problematic_brews} --overwrite
  # done
  brew missing

  if hash mise 2>/dev/null ; then
    echo -e "\nUpdating mise plugins..."
    $(brew --prefix mise)/bin/mise up
    # `up` only upgrades installed tools; install ones newly added to the configs
    $(brew --prefix mise)/bin/mise install
    # drop versions no tracked config needs (and forget deleted configs, the "broken symlinks" below)
    $(brew --prefix mise)/bin/mise prune --yes
  fi

  # the shared pi config (dotfiles_private) is work-only: its packages, MCP servers and skills need work access
  if ${IS_WORK_MACHINE} && hash pi 2>/dev/null ; then
    # pi itself is a mise tool (updated by `mise up` above). Its packages are pinned to exact
    # versions, and `pi update --extensions` never moves a pin, so bump each pin to the newest
    # release first. settings.json is versioned, so every bump shows up as a reviewable diff.
    echo -e "\nUpdating pi packages..."
    pi_settings=~/.pi/agent/settings.json
    for src1 in $(jq -r '.packages[] | if type == "string" then . else .source end' "${pi_settings}"); do
      case ${src1} in
        npm:*@*)
          spec1=${src1#npm:}; old1=${spec1##*@}
          new1=$(npm view "${spec1%@*}" version 2> /dev/null) ;;
        git:github.com/*@*)
          repo1=${src1#git:github.com/}; old1=${repo1##*@}; repo1=${repo1%@*}
          new1=$(gh api "repos/${repo1}/releases/latest" --jq .tag_name 2> /dev/null) || \
            new1=$(gh api "repos/${repo1}/tags" --jq '.[0].name' 2> /dev/null) || new1="" ;;
        *) continue ;;
      esac
      # only real versions on both sides (skips unpinned sources and failed lookups)
      [[ ${old1} =~ ^v?[0-9] && ${new1} =~ ^v?[0-9] && ${new1} != "${old1}" ]] || continue
      echo "  ${src1%@*}: ${old1} -> ${new1}"
      # write through the symlink (cat >), so the versioned file is the one that changes
      jq --arg old "${src1}" --arg new "${src1%@*}@${new1}" '.packages |= map(
        if type == "string" then (if . == $old then $new else . end)
        elif .source == $old then .source = $new else . end)' "${pi_settings}" > "${pi_settings}.new" && \
        cat "${pi_settings}.new" > "${pi_settings}"
      rm -f "${pi_settings}.new"
    done
    pi update --extensions
    pi update --models

    echo -e "\nUpdating pi skill directories that are git checkouts..."
    for dir1 in $(jq -r '.skills[]?' "${pi_settings}"); do
      dir1=${dir1/#\~/${HOME}}
      git -C "${dir1}" rev-parse --is-inside-work-tree > /dev/null 2>&1 && git -C "${dir1}" pull --ff-only --quiet
    done
  fi

  if hash steampipe 2>/dev/null ; then
    echo -e "\nUpdating steampipe plugins..."
    # `update --all` silently skips plugins that are configured (~/.steampipe/config) but not installed,
    # and a bare `plugin install` errors "No connections or plugins configured", so name them
    steampipe plugin install --progress=false $(grep -hoE '^ *plugin *= *"[^"]+"' ~/.steampipe/config/*.spc 2> /dev/null | cut -d'"' -f2 | sort -u)
    steampipe plugin update --all
  fi

  /bin/rm -vr ~/.gradle/caches/* 2> /dev/null || echo
  [[ -d ~/.cache/uv/archive-v0 ]] && $(brew --prefix findutils)/libexec/gnubin/find ~/.cache/uv/archive-v0/ -mindepth 1 -maxdepth 1 -type d -mtime +30 -print -exec rm -r '{}' +
  if [[ ${GHA_CI_RUN} != true ]]; then
    # /usr/bin/sudo /bin/rm -vr /System/Library/Speech/Voices/* 2> /dev/null || echo
    # /usr/bin/sudo /bin/rm -vr /private/var/tmp/* 2> /dev/null || echo
    # /usr/bin/sudo /usr/sbin/purge
    # /usr/bin/sudo /usr/sbin/periodic daily weekly monthly
    # /usr/bin/sudo rm -vr ~/Library/Caches/*

    # ensure credential files for development are locked down
    for item1 in ~/.docker ~/.m2 ~/.pgpass ~/.vnc/passwd ~/.jspm/config ~/.npmrc \
     ~/.terraform.d/credentials.tfrc.json ~/.config/argocd/config; do
      [[ -f ${item1} ]] && $(brew --prefix coreutils)/libexec/gnubin/chmod -c 600 ${item1}
      [[ -d ${item1} ]] && $(brew --prefix findutils)/libexec/gnubin/find ${item1} -type d -exec chmod -v 700 '{}' \;
    done
  fi

  # the two reports below skip (prune) these folders entirely: macOS-protected ones (Desktop,
  # Documents, Downloads, media; iCloud Drive lives in Library) would otherwise trigger privacy
  # prompts naming `find`, and none of them hold dotfiles. Emptying the trash (above) is separate.
  home_prune=(-path "${HOME}/Library")
  for dir1 in build .virtualenvs .Trash Desktop Documents Downloads Pictures Music Movies; do
    home_prune+=(-o -path "${HOME}/${dir1}")
  done

  echo -e "\nPrint any dead links in home directory..."
  $(brew --prefix findutils)/libexec/gnubin/find "${HOME}" \( "${home_prune[@]}" \) -prune -o \
    -xtype l -exec echo 'Broken symlink: {}' \; 2> /dev/null
    # -exec rm -v '{}' \;

  echo -e "\nPrint any unmanaged dotfiles..."
  $(brew --prefix findutils)/libexec/gnubin/find "${HOME}" -mindepth 1 -maxdepth 2 \
    \( "${home_prune[@]}" -o -path "${HOME}/.claude" -o -path "${HOME}/.agents" \) -prune -o \
    -type f -name ".[^.]*" -not \( -name ".DS_Store" -or -name ".localized" \
    -or -name "*_history" -or -name "*hst" -or -name "*hist" \
    -or -name ".tool-versions.*" -or -name ".fzf.*" -or -name ".viminfo" \
    -or -name ".*_session_token" -or -name ".CFUserTextEncoding" \
    -or -name ".wget-hsts" -or -name ".zcompdump" \
    -or -name ".macos_*.json" -or -name .gitignore -or -name .yarnrc \
    -or -name .npmrc -or -name .claude.json -or -name "*.bak" -or -name "*.backup" -or -name "*.backup.*" \) \
    -exec echo 'Unmanaged dotfile: {}; Track with \"homeshick track dotfiles <name>\"?' \; 2> /dev/null

  # git reaches GitHub over HTTPS with gh's login (url.insteadOf in .gitconfig); SSH remotes still
  # work through that rewrite, but list them so they can be switched to HTTPS
  echo -e "\nPrint any repos with GitHub SSH remotes (fix: git remote set-url origin https://github.com/...)..."
  for dir1 in ~/build/ ~/.homesick/repos/ ; do
    find ${dir1} -maxdepth 6 -path "*/.git/config" -exec grep -HE 'url = (git@github\.com:|ssh://git@github\.com/)' '{}' \;
  done

  echo -e "\nUpdating macos App Store apps..."
  # authenticate to apple account if necessary
  # if [[ ${GHA_CI_RUN} != true ]] && [[ ! $($(brew --prefix mas)/bin/mas account) ]]; then
  #   passman Apple && $(brew --prefix mas)/bin/mas signin appleid@${CUSTOM_HOME_DOMAIN}
  # fi
  # $(brew --prefix mas)/bin/mas/bin/mas upgrade
  # "$(brew --prefix mas)/bin/mas/bin/mas list" finds more with sudo prefix

  echo -e "\nUpdating macos system..."
  /usr/sbin/softwareupdate --install --all
  # /usr/sbin/softwareupdate --restart
  # sudo /usr/bin/xcode-select --switch /Library/Developer/CommandLineTools
  # sudo /usr/bin/xcodebuild -license accept 2> /dev/null
  if [[ ${GHA_CI_RUN} != true ]]; then
    # TODO: Must reboot immediately else the Finder can get disk sync issues and error -43?
    echo -e "\nChecking macos disk health."
    echo "Verifying disk health at $(/bin/date +%Y-%m-%d). \
    # This will freeze the system for a couple minutes." | /usr/bin/wall
    # for DEV in disk1 disk1s{1..4}; do
      # /usr/bin/sudo /usr/sbin/diskutil verifyVolume /dev/${DEV}
      # sudo diskutil repairVolume /dev/${DEV}
    # done
    # launchd runs have no terminal for a sudo password; only verify when sudo is usable
    if [[ -t 0 ]] || /usr/bin/sudo -n true 2> /dev/null; then
      /usr/bin/sudo /usr/sbin/diskutil verifyDisk /dev/disk0
    else
      echo "Skipping disk verify: needs sudo (run ~/.workstation_update.sh in a terminal)"
    fi
    echo "Finished verifying disk health at $(/bin/date +%Y-%m-%d)." | /usr/bin/wall
    # sudo diskutil repairDisk /dev/disk0
  fi

elif [[ $(uname) == "Linux" ]] ; then
  # only proceed for Linux workstations, not servers
  if [[ ! -d /usr/share/xsessions ]] && [[ ${GHA_CI_RUN} != true ]]; then
    echo "Quitting workstation setup on what appears to be a linux server"
    exit 0
  fi
  if [[ -f /etc/redhat-release ]] ; then
    sudo yum update -y
  elif [[ -f /etc/os-version ]] ; then
    sudo apt-get update && sudo apt-get upgrade -y
    # TODO: compare installed versions of devtools with latest available versions of devtools
  fi
fi

if [[ ${GHA_CI_RUN} != true ]]; then
   echo -e "\nClear old log files."
  /usr/bin/find /var/tmp -type f -name "workstation_update_*.log" -user $(whoami) -mtime +90 -print -delete
fi
# close out logging
) 2>&1 | tee -a ${LOG}
