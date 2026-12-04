# PATH
typeset -U path
# Sublime Text's subl, which its app bundle doesn't put on PATH.
path=(
  ~/bin(N) ~/.local/bin
  "/Applications/Sublime Text.app/Contents/SharedSupport/bin"(N)
  $path
)

# Shared environment. Host-specific values and secrets go in ~/.zshrc.local.
[[ $OSTYPE == darwin* ]] && (( $+commands[subl] )) && export EDITOR='subl -w' VISUAL='subl -w'

export WM=https://nodes.wavesnodes.com
export WT=https://nodes-testnet.wavesnodes.com
export WS=https://nodes-stagenet.wavesnodes.com

# History
HISTFILE=~/.zsh_history HISTSIZE=50000 SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_reduce_blanks
setopt autocd interactive_comments

# Tools (mise first: it provides starship, fzf, jq)
eval "$(~/.local/bin/mise activate zsh)"

# IntelliJ IDEA Light.icls
# jq order: null, false, true, number, string, array, object, key.
export JQ_COLORS='38;2;108;112;126:38;2;0;51;179:38;2;0;51;179:38;2;23;80;235:38;2;6;125;23:38;2;8;8;8:38;2;8;8;8:38;2;135;16;148'

# Match IDEA's completion popup, caret row, and selected items.
# bg:-1 keeps the terminal profile's background. fzf-tab reads these too.
export FZF_DEFAULT_OPTS='--color=light,fg:#080808,bg:-1,fg+:#080808,bg+:#a6d2ff,gutter:#f5f8fe,selected-fg:#080808,selected-bg:#a6d2ff,hl:#0033b3:bold,hl+:#0033b3:bold,selected-hl:#0033b3:bold,query:#080808,prompt:#0033b3,pointer:#0033b3,marker:#871094,spinner:#067d17,info:#5a5d6b,header:#5a5d6b,footer:#5a5d6b,label:#5a5d6b,border:#dfe1e5,scrollbar:#aeb3c2,preview-fg:#080808,preview-bg:-1'
zstyle ':fzf-tab:*' use-fzf-default-opts yes

# ls, completion lists, and the fzf-tab cd preview (GNU-style ls needed for LS_COLORS).
# On macOS use Homebrew's g-prefixed GNU ls/grep only for these two commands, so
# cp, sed, etc. stay BSD (cp -c clonefile keeps working).
(( $+commands[gls] )) && _ls=gls || _ls=ls
(( $+commands[ggrep] )) && _grep=ggrep || _grep=grep
() {
  local -a c=(
    'no=38;2;8;8;8' 'fi=38;2;8;8;8' 'di=38;2;0;51;179' 'ln=38;2;135;16;148'
    'ex=38;2;6;125;23' 'or=38;2;178;50;71' 'mi=38;2;178;50;71'
    'pi=38;2;90;93;107' 'so=38;2;90;93;107' 'bd=38;2;90;93;107' 'cd=38;2;90;93;107'
    'su=38;2;6;125;23' 'sg=38;2;6;125;23' 'tw=38;2;0;51;179' 'ow=38;2;0;51;179' 'st=38;2;0;51;179'
  )
  export LS_COLORS=${(j.:.)c}
}
alias ls="$_ls --color=auto"
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':fzf-tab:*' group-colors $'\e[38;2;90;93;107m'
zstyle ':fzf-tab:complete:cd:*' fzf-preview "$_ls -1 --color=always -- \$realpath"

# grep: match = IDEA search result (black on #fcd47e); file = field, line = number,
# separator = comment. Keep each value at most 25 characters (ugrep's limit).
export GREP_COLORS='ms=38;5;16;48;2;252;212;126:mc=38;5;16;48;2;252;212;126:fn=38;2;135;16;148:ln=38;2;23;80;235:bn=38;2;23;80;235:se=38;2;140;140;140'
alias grep="$_grep --color=auto"
unset _ls _grep

# Plugins: plain git clones (install.sh clones them; zsh-plugins-update pulls them).
# Order matters: completions on fpath -> compinit -> fzf-tab -> widget-wrapping plugins.
ZSH_PLUGINS=${XDG_DATA_HOME:-~/.local/share}/zsh-plugins
fpath=($ZSH_PLUGINS/zsh-completions/src $fpath)
zsh-plugins-update() {
  local d
  for d in $ZSH_PLUGINS/*(/); do print -r -- ${d:t}; git -C $d pull --ff-only -q; done
  rm -f ~/.zcompdump
}

# Completion: rebuild the dump at most once a day
autoload -Uz compinit
() {
  setopt local_options extended_glob   # (#q) qualifiers need it
  if [[ -n $1(#qN.mh+24) ]]; then compinit; touch $1; else compinit -C; fi
} ~/.zcompdump
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' menu no

# Plugins (history substring search goes after syntax highlighting, as its README asks).
# Matches found by Up/Down use the IDEA search result colors.
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND='fg=#000000,bg=#fcd47e'
HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND='fg=#b23247'
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1
() {
  local p
  for p in fzf-tab zsh-autosuggestions fast-syntax-highlighting zsh-history-substring-search; do
    [[ -r $ZSH_PLUGINS/$p/$p.plugin.zsh ]] && source $ZSH_PLUGINS/$p/$p.plugin.zsh
  done
}

# Use editor token colors for the command line and autosuggestions.
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#767a8a'
if (( ${+FAST_HIGHLIGHT_STYLES} )); then
  () {
    local token prefix=${FAST_THEME_NAME:-}
    for token in default alias suffix-alias builtin function command hashed-command \
      path path_pathseparator commandseparator assign redirection back-quoted-argument recursive-base \
      assign-array-bracket for-loop-separator case-parentheses bracket-level-1 exec-descriptor; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#080808'
    done
    for token in reserved-word subcommand precommand globbing globbing-ext history-expansion \
      for-loop-operator here-string-tri single-sq-bracket double-sq-bracket double-paren \
      bracket-level-2 correct-subtle; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#0033b3'
    done
    for token in variable for-loop-variable mathvar single-hyphen-option double-hyphen-option \
      back-or-dollar-double-quoted-argument back-dollar-quoted-argument here-string-var \
      global-alias bracket-level-3; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#871094'
    done
    for token in single-quoted-argument double-quoted-argument dollar-quoted-argument \
      here-string-text optarg-string; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#067d17'
    done
    for token in mathnum for-loop-number optarg-number; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#1750eb'
    done
    for token in case-condition paired-bracket subtle-bg; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#080808,bg=#a6d2ff'
    done
    for token in unknown-token matherr incorrect-subtle; do
      FAST_HIGHLIGHT_STYLES[$prefix$token]='fg=#b23247'
    done
    FAST_HIGHLIGHT_STYLES[${prefix}comment]='fg=#767a8a,italic'
    FAST_HIGHLIGHT_STYLES[${prefix}path-to-dir]='fg=#0033b3,underline'
    FAST_HIGHLIGHT_STYLES[${prefix}case-input]='fg=#080808'
    FAST_HIGHLIGHT_STYLES[${prefix}subtle-separator]='fg=#5a5d6b'
    FAST_HIGHLIGHT_STYLES[${prefix}secondary]=''
  }
fi

# Keybindings
bindkey -e
# Up/Down: cycle through history entries containing what's typed, anywhere in the line.
# Both arrow key encodings: terminals send ^[O… in application mode.
if (( $+widgets[history-substring-search-up] )); then
  bindkey '^[[A' history-substring-search-up   '^[OA' history-substring-search-up
  bindkey '^[[B' history-substring-search-down '^[OB' history-substring-search-down
else
  bindkey '^[[A' history-search-backward '^[OA' history-search-backward
  bindkey '^[[B' history-search-forward  '^[OB' history-search-forward
fi
# Ctrl-R, Ctrl-T, Alt-C. Tab: fzf handles **<Tab>, everything else falls through to fzf-tab.
(( $+commands[fzf] )) && source <(fzf --zsh)

# Prompt
eval "$(starship init zsh)"

# Transient prompt: collapse the previous prompt to just the starship character
# once a command is submitted (starship has no native zsh transience).
_starship_transient_prompt() {
  PROMPT='%B%(?.%F{#067d17}.%F{#b23247})❯%f%b '
  RPROMPT=''
  zle .reset-prompt
}
_starship_restore_prompt() {
  PROMPT=$_starship_full_prompt
  RPROMPT=$_starship_full_rprompt
}
_starship_full_prompt=$PROMPT _starship_full_rprompt=$RPROMPT
autoload -Uz add-zle-hook-widget add-zsh-hook
add-zle-hook-widget zle-line-finish _starship_transient_prompt
add-zsh-hook precmd _starship_restore_prompt

# Host-specific settings and secrets (not in the repo). Last, so it can override.
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
