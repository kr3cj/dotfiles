#!/bin/zsh
# shellcheck disable=SC1071 # zsh script; shellcheck cannot parse zsh
LOG2=/var/tmp/workstation_setup_$(date +%Y-%m-%d-%H:%M:%S).log
(
# the purpose of this script is to house all initial workstation customizations in linux or macos

if [[ ${GHA_CI_RUN} != true ]]; then
  /usr/bin/read -p "System looks new. Press enter to start installing workstation software."
fi

export IS_MACOS="false"
export IS_LINUX="false"
export IS_ARM="false"
case "$(uname)" in
  Darwin)
    IS_MACOS="true" ;;
  Linux)
    IS_LINUX="true" ;;
  *)
    echo "Unable to determine linux or macos" ;;
esac
case "$(uname -m)" in
  arm64)
    export IS_ARM="true"
esac

# only proceed for workstations, not servers
if [[ ${GHA_CI_RUN} != true ]]; then
  if [[ ${IS_LINUX} == true ]] && [[ ! -d /usr/share/xsessions ]]; then
    echo "Quitting workfstation setup on what appears to be a linux server"
    exit 0
  fi
fi

# echo "Need sudo password to setup passwdless sudo"
# if ! sudo grep -q $(whoami) /etc/sudoers && [[ ${GHA_CI_RUN} != true ]]; then
#   sudo bash -c "echo \"$(whoami) ALL=(ALL) NOPASSWD: ALL\" >> /etc/sudoers"
# fi

echo -e "\nInstalling Homebrew..."
NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
BREWBIN_PATH="/usr/local/bin/brew"
[[ "$(uname -m)" == "arm64" ]] && BREWBIN_PATH="/opt/homebrew/bin/brew"
BASE_PATH="$(${BREWBIN_PATH} --prefix)"
export PATH="${BASE_PATH}/bin:${PATH}"
echo -e "\nInstalling brew packages..."
# third-party taps must be trusted before brew will load their formulae
for tap1 in datadog/lapdog; do brew tap ${tap1}; done
brew trust datadog/lapdog

# install software on macos
if ${IS_MACOS}; then
  echo "Configuring macos. This will take an hour or so."
  # see http://meng6.net/pages/computing/installing_and_configuring/installing_and_configuring_command-line_utilities/
  brew_options=" --default-names --with-default-names --with-gettext --override-system-vi \
    --override-system-vim --custom-system-icons"
  # install main apps into user Applications to avoid admin permission requirements for upgrades
  # a browser installed by hand can only be adopted by brew if the terminal has App Management
  # permission; otherwise its cask fails with "Operation not permitted"
  if [[ -d "/Applications/Brave Browser.app" ]] && ! brew list --cask brave-browser > /dev/null 2>&1; then
    echo "Brave is installed outside Homebrew. Grant your terminal App Management first:"
    echo "  System Settings > Privacy & Security > App Management"
    /usr/bin/read -p "Press enter once done..."
  fi
  brew bundle --file ~/.homesick/repos/dotfiles/Brewfile
  # zsh compinit rejects group-writable completion dirs ("insecure directories")
  chmod g-w "$(brew --prefix)/share"
  HOMEBREW_CASK_OPTS=""

  echo "Configuring new brew packages"

  # liquidprompt customizations deferred until merges are made for:
  #  bschwedler:feature/kubernetes-context and pull/476
  # standard customizations already tracked by dotfiles via ~/.liquidpromptrc

  # input license for intellij, then goland should detect it, then remove intellij?

  # install mise tools
  export PATH="${HOME}/.local/share/mise/shims:${PATH}"
  mise install

  # pip3 install --upgrade distribute
  # pip3 install --upgrade pip
  # pip3 install pylint virtualenv yq==2.2.0

  # tmux plugins
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
  # tpm needs a running tmux server; a detached session starts one and loads ~/.tmux.conf
  tmux new-session -d -s bootstrap
  ~/.tmux/plugins/tpm/bin/install_plugins
  tmux kill-session -t bootstrap

  # sudo approval by corporate software only exists on an MDM-managed (work) Mac
  if profiles status -type enrollment 2> /dev/null | grep -q "MDM server:"; then
    /usr/bin/read -p "Push enter when sudo is auth'd by corporate software..."
  fi
  sudo -l || return 1
  echo "Remove this stuff that I don't use on macos"
  sudo rm -rf /Applications/{iMovie.app,GarageBand.app,Pages.app,Numbers.app}

  # docker/colima
  mkdir -p "${HOME}/.docker/cli-plugins"
  ln -sfn "$(brew --prefix docker-compose)/bin/docker-compose" "${HOME}/.docker/cli-plugins/docker-compose"
  ln -sfn "$(brew --prefix docker-buildx)/bin/docker-buildx" "${HOME}/.docker/cli-plugins/docker-buildx"
  ${BASE_PATH}/bin/colima start

  # TODO: use openvpn to connect to Mullvad via CLI
  #  https://helpdesk.privateinternetaccess.com/hc/en-us/articles/219437987-Installing-OpenVPN-PIA-on-MacOS
  # old google-photos-backup available at
  #  https://onedrive.live.com/?authkey=%21AACjGt3FG05pkGM&cid=8E2F81FF61FCF79E&id=8E2F81FF61FCF79E%21104613&parId=8E2F81FF61FCF79E%2187733&o=OneUp

    # install atom editor plugins
  # apm install auto-update-packages open-terminal-here minimap language-hcl \
  #   markdown-toc terraform-fmt \
  #   language-groovy file-icons tree-view-git-status highlight-selected git-plus \
  #   linter linter-ui-default intentions busy-signal \
  #   linter-checkbashisms linter-terraform-syntax language-terraform
  # language-terraform autocomplete-bash-builtins terminal-plus

  # install visual studio code extensions (weird hack required)
  cat << EOF > /var/tmp/vscode_installs.sh
#!$(which bash)
EOF
  for extension1 in \
    DavidAnson.vscode-markdownlint \
    eamodio.gitlens \
    GitHub.vscode-pull-request-github \
    hashicorp.terraform \
    moshfeu.compare-folders \
    ms-python.python \
    redhat.vscode-yaml \
    timonwong.shellcheck \
    ; do
    echo "code --install-extension ${extension1}" >> /var/tmp/vscode_installs.sh
  done
  bash /var/tmp/vscode_installs.sh && rm -v /var/tmp/vscode_installs.sh
  echo "Grab Personal Access Token from GitHub; put into vscode"

  # gce and gke stuff (https://cloud.google.com/sdk/docs/quickstart-mac-os-x)
  # TODO: fix for newer versions
  # go get golang.org/x/tools/cmd/godoc

  # sudo approval by corporate software only exists on an MDM-managed (work) Mac
  if profiles status -type enrollment 2> /dev/null | grep -q "MDM server:"; then
    /usr/bin/read -p "Push enter when sudo is auth'd by corporate software..."
  fi
  sudo -l || return 1
  [[ -d ~/build/github ]] || mkdir -pv ~/build/github

  cd ~/build/github
  for repo1 in \
   helm/charts \
   cleanbrowsing/dnsperftest \
   DataDog/datadog-serverless-functions \
   DataDog/Miscellany \
   wshobson/agents \
   ; do
    git clone https://github.com/${repo1}.git
  done
  # prep for home nfs mount
  [[ -d ~/Documents/share1 ]] || mkdir ~/Documents/share1
  [[ -d ~/Pictures/share1 ]] || mkdir ~/Pictures/share1

  ### Rest requires bash v5+ and authenticated password manager cli for private dotfiles ###
  if [[ ${GHA_CI_RUN} != true ]]; then
    # secret zero: the private setup needs the password manager CLI signed in. Full path, since
    # this script's parent shell hasn't picked up the mise shims yet.
    op_cli=~/.local/share/mise/shims/op
    until ${op_cli} vault list > /dev/null 2>&1; do
      echo -e "\nSign in to the password manager CLI. Either open the desktop app, sign in, and turn on"
      echo "  its CLI integration (Settings → Developer → Integrate with CLI), then press enter;"
      echo "or type s to sign in here instead (a session in another tab won't reach this script)."
      /usr/bin/read -r "?[enter/s] " answer1
      if [[ ${answer1} == s ]]; then
        [[ -n $(${op_cli} account list 2> /dev/null) ]] || ${op_cli} account add
        eval "$(${op_cli} signin)"
      fi
    done
    # ~/.ssh/config points every host at this agent socket
    until [[ -S ~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock ]]; do
      echo -e "\nIn the password manager app, turn on Settings → Developer → Use the SSH Agent."
      /usr/bin/read -p "Press enter once done..."
    done
    zsh ~/.workstation_setup_private.sh
    echo -e "\nDone. Open a new terminal tab to load the new shell setup."
  else
    echo -e "\nInitial macos System setup completed."
  fi

fi

# install software on linux
if ${IS_LINUX} && ! hash packer 2>/dev/null ; then
  is_debian="false"
  is_rhel="false"

  if [[ -f /etc/redhat-release ]] ; then
    is_rhel="true"
  elif [[ -f /etc/os-release ]] ; then
    is_debian="true"
  else
    echo "Unable to determine unix distro."
  fi
  if ${is_debian} ; then
    echo "Configuring Debian. This will take a few minutes."
    sudo apt-get update
    sudo apt-get install -y apt-transport-https ca-certificates curl git software-properties-common
    sudo apt-get install -y python-dev python3 tmux ack-grep jq xclip aria2
    # lastpass
    # echo "For LastPass CLI, see https://github.com/lastpass/lastpass-cli/blob/master/README.md#debianubuntu"

    # if you must install docker on a full blown OS
    sudo apt-get update
    sudo apt-get install -y docker-ce
    sudo /usr/bin/systemctl enable docker
    sudo groupadd docker || true
    sudo usermod -aG docker ${USER}

    # kubectl (TODO: move to shared function)
    wget -O kubectl https://storage.googleapis.com/kubernetes-release/release/$(curl -s \
      https://storage.googleapis.com/kubernetes-release/release/stable.txt)/bin/linux/amd64/kubectl
    chmod +x ./kubectl
    sudo mv -v ./kubectl /usr/local/bin/
    # kops (TODO: move to shared function)
    wget -O kops https://github.com/kubernetes/kops/releases/download/$(curl -s \
      https://api.github.com/repos/kubernetes/kops/releases/latest \
      | grep tag_name | cut -d '"' -f 4)/kops-linux-amd64
    chmod +x ./kops
    sudo mv -v ./kops /usr/local/bin/
    # helm (TODO: move to shared function)
    curl https://raw.githubusercontent.com/kubernetes/helm/master/scripts/get | bash

    # TODO: create function for installing minikube, kubectl etc (in linux) with curl+chmod+mv commands
    # minikube_version=$(curl -s https://api.github.com/repos/kubernetes/minikube/releases/latest | jq -r '.tag_name')
    # curl -Lo minikube https://storage.googleapis.com/minikube/releases/${minikube_version}/minikube-darwin-amd64
    #   chmod -v +x minikube
    #   sudo mv -v minikube /usr/local/bin/

    # terraform (TODO: move to shared function)
    wget -O terraform.zip $(echo "https://releases.hashicorp.com/terraform/$(curl -s \
      https://checkpoint-api.hashicorp.com/v1/check/terraform | jq -r -M '.current_version')/terraform_$(curl -s \
      https://checkpoint-api.hashicorp.com/v1/check/terraform | jq -r -M '.current_version')_linux_amd64.zip")
    unzip terraform.zip -d /usr/local
    chmod +x ./terraform
    sudo mv -v ./terraform /usr/local/bin/

    # packer (TODO: move to shared function)
    wget -O packer.zip $(echo "https://releases.hashicorp.com/packer/$(curl -s \
      https://checkpoint-api.hashicorp.com/v1/check/packer| jq -r -M '.current_version')/packer$(curl -s \
      https://checkpoint-api.hashicorp.com/v1/check/packer| jq -r -M '.current_version')_linux_amd64.zip")
    unzip packer.zip -d /usr/local
    chmod +x ./packer
    sudo mv -v ./packer /usr/local/bin/

    # docker-compose (TODO: move to shared function)
    curl -L https://github.com/docker/compose/releases/download/$(curl -s https://api.github.com/repos/docker/compose/releases/latest | jq -r '.tag_name')/run.sh > \
      /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    docker-compose --version

    [[ -x ~/.work_setup.sh ]] && ~/.work_setup.sh

  elif ${is_rhel} ; then
    echo "Configuring RHEL. This will take a few minutes."
    sudo yum install -y python-dev python3 tmux ack lastpass-cli git curl xclip aria2
  fi
  # pip
  sudo wget https://bootstrap.pypa.io/get-pip.py
  sudo python get-pip.py && rm get-pip.py
  sudo pip install --upgrade setuptools
  # install liquidprompt for linux
  cd
  git clone https://github.com/nojhan/liquidprompt.git
  source liquidprompt/liquidprompt
  # install the rest via pip
    # sudo easy_install pip
  # vagrant, packer, python2+3, ansible, ruby, virtualbox?, gems, docker-ce, fleetctl, java, dos2unix
  # aws and gce/gke CLIs will be installed via ~/.bashrc.d/*
  sudo pip install PyYAML jinja2 paramiko ansible packer vagrant markupsafe
fi

# close out logging
) 2>&1 | tee -a ${LOG2}
