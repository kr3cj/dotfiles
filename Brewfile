# tap "homebrew/bundle"
# tap "homebrew/cask"
# tap "homebrew/core"
tap "datadog/lapdog"

### base software (gnu core utilities)
brew "coreutils"
brew "binutils"
brew "curl"
brew "diffutils"
brew "ed"
brew "findutils"
brew "gawk"
# brew "gdb" # no bottle for Apple Silicon; gdb needs more actions to work. See `brew info gdb`
brew "gnu-indent"
brew "gnu-sed"
brew "gnu-tar"
brew "gnu-which"
brew "gnupg"
brew "gnupg"
brew "gnutls"
brew "gpatch"
brew "grep"
brew "guile"
brew "gzip"
brew "ipcalc"
brew "screen"
brew "watch"
brew "wdiff"
brew "wget"

### install newer utilities
brew "bash"
brew "file-formula"
# brew "gh" # use mise instead
brew "git"
brew "less"
brew "liquidprompt"
brew "rsync"
brew "sops"
brew "tcpdump"
brew "unzip"
brew "vim" # ruby
### not sure what these are for
brew "docker-credential-helper"
brew "m4"

### install extra tools I like
brew "ack"
brew "bash-completion"
brew "certigo"
brew "cfssl"
brew "colima"
brew "dive"
brew "docker"
brew "docker-buildx"
brew "docker-compose"
# brew "dos2unix"
# brew "ec2-instance-selector"
# brew "fzf" # use mise instead
brew "gnu-getopt"
brew "hub" # use mise instead but not working with "arm" using version "v2"
brew "mas"
brew "mise"
brew "mtr"
brew "nmap"
brew "pstree"
# brew "shellcheck" # use mise instead
# brew "sslyze" # no bottle for Apple Silicon; using certigo instead
brew "step"
brew "tmux"
brew "tree"
brew "reattach-to-user-namespace"
# brew "uv" # use mise instead
# AI tools
# brew "gemini-cli"
# brew "sst/tap/opencode"
# brew "atlassian/homebrew-acli" # use mise instead
# brew "databricks/tap/databricks" # use mise instead
brew "datadog/lapdog/lapdog" # expat + python@3.13
# brew "ripgrep" # use mise instead
# copilot cli but https://github.com/github/copilot-cli/issues/19

### load testing clients
brew "hey" # use mise instead but not working
brew "siege"
# brew "artillery"
# brew "gauntlet"

### dev stuff
# brew "android-platform-tools"
# brew "ansible"
brew "gitleaks"
brew "git-filter-repo"
brew "go"
# brew "golang" # use mise instead
# brew "fwdcloudsec/granted/granted" # use mise instead
brew "jid"
brew "make"
# brew "maven"
# brew "mysql-client"
# brew "node" # use mise nodejs instead
# brew "perl518" # tap homebrew/versions
brew "python@3.14" # use mise instead but required by nmap and vim
# brew "rbenv"
brew "ruby" # use mise instead but required by vim
# brew "ruby-build"
# brew "svn"
# brew "terraform_landscape"
brew "tfenv"
# brew "travis"

### dont use these anymore
# brew "aria2" # torrent_client(aria2c)
# brew "awless" # no longer maintained (cask "wallix/awless")
# brew "fleetctl"
# brew "go-jira"
# brew "lastpasscli"
# brew "macvim" --with-override-system-vim --custom-system-icons
# brew link --overwrite macvim
# brew linkapps macvim
# brew "nano
# brew "openshift-cli"
# brew "packer"
# brew "vault"
# brew "zsh"

### install these using corporate installer
# slack zoom

### desktop installs
# first, install user casks
cask_args appdir: '~/Applications'

# cask "alfred"
cask "firefox"
cask "gimp"
# cask "goland"
# cask "intellij-idea"
# cask "intellij-idea-ce"
cask "iterm2"
# cask "keystore-explorer"
# cask "librecad"
# cask "pycharm-ce"
cask "raspberry-pi-imager"
# cask "claude-code" # use mise instead

# now install system casks
cask_args appdir: '/Applications'

# password manager desktop app: must live in /Applications; provides the SSH agent (CLI comes from mise)
cask "1password"
# cask "android-file-transfer"
cask "brave-browser"
cask "github"
# cask "microsoft-edge"
cask "spotify"
cask "visual-studio-code"
# cask "warp"
# cask "wireshark" # needs sudo; install from Self Service

### App Store installs won't work until authenticated to apple account
mas "CopyClip", id: 595191960
# mas "Keynote", id: 409183694
mas "Magnet", id: 441258766
# mas "Microsoft Remote Desktop", id: 1295203466
