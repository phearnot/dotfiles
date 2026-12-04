#!/usr/bin/env bash
# Set up the IntelliJ IDEA Light terminal config on macOS or Linux.
# Safe to rerun: steps already done are skipped, replaced files are backed up.
set -euo pipefail

plugins_dir=${XDG_DATA_HOME:-$HOME/.local/share}/zsh-plugins
plugins=(
  zsh-users/zsh-completions
  Aloxaf/fzf-tab
  zsh-users/zsh-autosuggestions
  zdharma-continuum/fast-syntax-highlighting
)

say()  { printf '\033[38;2;0;51;179m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[38;2;178;50;71mwarning:\033[0m %s\n' "$*" >&2; }
need() { command -v "$1" >/dev/null || { warn "$1 is required; install it and rerun."; exit 1; }; }

need git
need zsh
need curl

# Run from curl (bash -c "$(curl ...)"), this script has no file and no repo
# around it: clone the repo, or update an existing clone, and run its copy.
src=${BASH_SOURCE[0]:-}
if [[ -n $src && -f $(dirname "$src")/.zshrc ]]; then
  repo=$(cd "$(dirname "$src")" && pwd -P)
else
  dest=${DOTFILES_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles}
  if [[ -d $dest/.git ]]; then
    say "Updating $dest"
    git -C "$dest" pull --ff-only -q || warn "Could not update $dest; installing from it as it is."
  else
    say "Cloning the dotfiles into $dest"
    git clone -q https://github.com/phearnot/dotfiles.git "$dest"
  fi
  exec bash "$dest/install.sh" "$@"
fi

# GNU ls and grep: macOS's BSD versions ignore LS_COLORS and GREP_COLORS.
if [[ $(uname -s) == Darwin ]]; then
  if command -v brew >/dev/null; then
    say "Installing GNU coreutils and grep with Homebrew"
    brew list coreutils >/dev/null 2>&1 || brew install coreutils
    brew list grep >/dev/null 2>&1 || brew install grep
  else
    warn "Homebrew not found: ls and grep will not use the IDEA colors. Install Homebrew and rerun."
  fi
fi

# Link a repo file into place, backing up whatever was there.
link() {
  local src=$repo/$1 dst=$2
  mkdir -p "$(dirname "$dst")"
  [[ -L $dst && $(readlink "$dst") == "$src" ]] && return
  if [[ -e $dst || -L $dst ]]; then
    mv "$dst" "$dst.bak.$(date +%Y%m%d%H%M%S)"
    say "Backed up $dst"
  fi
  ln -s "$src" "$dst"
  say "Linked $dst"
}
link .zshrc            "$HOME/.zshrc"
link starship.toml     "$HOME/.config/starship.toml"
link mise-config.toml  "$HOME/.config/mise/config.toml"
link gitconfig         "$HOME/.config/git/config"
link bin/tmpsh         "$HOME/.local/bin/tmpsh"

# Sublime Text settings and color scheme, if Sublime Text is installed.
if [[ $(uname -s) == Darwin ]]; then
  subl_dir="$HOME/Library/Application Support/Sublime Text"
  subl_app=/Applications/Sublime\ Text.app
else
  subl_dir=${XDG_CONFIG_HOME:-$HOME/.config}/sublime-text
  subl_app=$(command -v subl || true)
fi
if [[ -d $subl_dir || -e $subl_app ]]; then
  link Preferences.sublime-settings     "$subl_dir/Packages/User/Preferences.sublime-settings"
  link "IDEA Light.sublime-color-scheme" "$subl_dir/Packages/User/IDEA Light.sublime-color-scheme"
fi

# ~/.gitconfig is the host-specific git config: git reads it after the shared
# one, and `git config --global` writes to it. Create it if missing.
gitlocal=$HOME/.gitconfig
op_sign=/Applications/1Password.app/Contents/MacOS/op-ssh-sign
if [[ ! -e $gitlocal ]]; then
  {
    echo '# Host-specific git config. Overrides ~/.config/git/config (shared, in the repo).'
    echo
    echo '# Commit signing: put in your SSH public key, then uncomment.'
    echo '# [user]'
    echo '#     signingkey = key::ssh-ed25519 AAAA...'
    if [[ -x $op_sign ]]; then
      echo '# [gpg "ssh"]'
      echo "#     program = \"$op_sign\""
    else
      echo '# With key:: the key must be in the SSH agent ($SSH_AUTH_SOCK). Without an agent,'
      echo '# use the private key file instead: signingkey = ~/.ssh/id_ed25519'
    fi
    echo '# [commit]'
    echo '#     gpgsign = true'
  } > "$gitlocal"
  say "Created $gitlocal"
elif grep -qE '^\[(pretty|alias|color)' "$gitlocal"; then
  warn "$gitlocal has [pretty], [alias] or [color] sections; they override the shared IDEA colors. Keep only host-specific settings there."
fi

# Linux: use the SSH agent forwarded from the Mac (OrbStack) for git signing and ssh.
# Host-specific, so it goes in ~/.zshrc.local. Skipped if the socket doesn't exist
# or ~/.zshrc.local already sets SSH_AUTH_SOCK.
if [[ $(uname -s) == Linux ]]; then
  ssh_sock=/opt/orbstack-guest/run/host-ssh-agent.sock
  if grep -qs 'SSH_AUTH_SOCK' "$HOME/.zshrc.local"; then
    :
  elif [[ -S $ssh_sock ]]; then
    printf '%s\n' "# SSH agent forwarded from the Mac by OrbStack (git signing, ssh)." \
      "if [[ -S $ssh_sock ]]; then export SSH_AUTH_SOCK=$ssh_sock; fi" >> "$HOME/.zshrc.local"
    say "Set SSH_AUTH_SOCK in ~/.zshrc.local"
  elif [[ -z ${SSH_AUTH_SOCK:-} ]]; then
    # Plain Linux without an agent (desktop sessions and ssh -A set SSH_AUTH_SOCK themselves).
    echo "Note: no SSH agent found. To sign commits here, set SSH_AUTH_SOCK in ~/.zshrc.local," \
      "or set user.signingkey in ~/.gitconfig to your private key file (e.g. ~/.ssh/id_ed25519)."
  fi
fi

# Ubuntu's /etc/zsh/zshrc runs compinit before ~/.zshrc and writes a dump
# without zsh-completions. Turn that off (harmless elsewhere).
if ! grep -qs '^skip_global_compinit=1' "$HOME/.zshenv"; then
  echo 'skip_global_compinit=1' >> "$HOME/.zshenv"
  say "Added skip_global_compinit=1 to ~/.zshenv"
fi

# mise provides starship, fzf, jq and gh.
if [[ ! -x $HOME/.local/bin/mise ]]; then
  say "Installing mise"
  curl -fsSL https://mise.run | sh
fi
say "Installing tools with mise"
"$HOME/.local/bin/mise" install --yes

# zsh plugins: plain shallow clones, loaded in order by .zshrc.
for p in "${plugins[@]}"; do
  d=$plugins_dir/${p#*/}
  [[ -d $d/.git ]] && continue
  say "Cloning $p"
  git clone --depth=1 -q "https://github.com/$p.git" "$d"
done

# Rebuild the completion index so it includes zsh-completions.
rm -f "$HOME/.zcompdump"

# Make zsh the login shell: this config only applies in zsh. Last, so a failed
# or cancelled password prompt doesn't block the steps above.
zsh_path=$(command -v zsh)
if [[ $(uname -s) == Darwin ]]; then
  login_shell=$(dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}')
else
  login_shell=$(getent passwd "$(id -un)" | cut -d: -f7)
fi
if [[ ${login_shell##*/} != zsh ]]; then
  if ! grep -qx "$zsh_path" /etc/shells; then
    warn "$zsh_path is not in /etc/shells. Add it (sudo), then run: chsh -s $zsh_path"
  else
    say "Changing your login shell to zsh (chsh may ask for your password)"
    chsh -s "$zsh_path" || warn "chsh failed. Run it yourself: chsh -s $zsh_path"
  fi
fi

cat <<EOF

Done. Open a new terminal window.
Terminal.app: in Settings > Profiles, set the background to white and the text to #080808.
Update plugins later with: zsh-plugins-update
EOF
[[ -d $HOME/.antidote ]] && echo "antidote is no longer used: you can delete ~/.antidote, ~/.zsh_plugins.txt, ~/.zsh_plugins.zsh and ~/.cache/antidote."
exit 0
