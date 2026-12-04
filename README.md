# IntelliJ IDEA Light colors in the terminal

`.zshrc` and `starship.toml` color zsh syntax highlighting, fzf and fzf-tab, Starship, jq, `ls` and `grep` with the exact RGB values from `Light.icls`. Use a white terminal background.

## Install

Needs `git`, `zsh` and `curl`; on macOS, also Homebrew.

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/phearnot/dotfiles/master/install.sh)"
```

This clones the repo into `~/.local/share/dotfiles` (set `DOTFILES_DIR` to choose another place) and runs `install.sh` from there; if the clone exists, it is fast-forwarded first. Use `bash -c`, not `curl … | bash`: piped, the script can't read your password for `chsh`.

The clone can live anywhere, and you can run `install.sh` from any clone, such as a working copy under `~/Projects`. It links files from wherever it is, so keep the clone after installing. The curl install clones over HTTPS, which can't push; to push from that machine, run `git -C ~/.local/share/dotfiles remote set-url origin git@github.com:phearnot/dotfiles.git`.

`install.sh` can be rerun safely. It:

- links `.zshrc`, `starship.toml`, `mise-config.toml` (as `~/.config/mise/config.toml`) `gitconfig` (as `~/.config/git/config`) and `gitignore` (as `~/.config/git/ignore`) into place, backing up any existing files to `*.bak.<timestamp>`;
- creates `~/.gitconfig` for host-specific git settings if it's missing, with 1Password SSH commit signing when 1Password is installed;
- installs mise, which installs starship, fzf, jq and gh;
- on macOS, installs GNU `coreutils` and `grep` with Homebrew, because the BSD `ls` and `grep` ignore `LS_COLORS` and `GREP_COLORS`;
- clones the zsh plugins into `~/.local/share/zsh-plugins` (no plugin manager);
- on Linux, sets `SSH_AUTH_SOCK` in `~/.zshrc.local` to the SSH agent OrbStack forwards from the Mac (`/opt/orbstack-guest/run/host-ssh-agent.sock`), if that socket exists and `SSH_AUTH_SOCK` isn't set there already; git signs commits through it;
- adds `skip_global_compinit=1` to `~/.zshenv`, because Ubuntu's system zshrc otherwise runs compinit first and leaves out zsh-completions;
- makes zsh your login shell with `chsh` if it isn't already (it may ask for your password; if it fails, or there's no terminal to ask in, the script prints the command to run yourself).

Then set the Terminal.app profile to a white background and `#080808` text. Run `zsh-plugins-update` to update the plugins.

### Ansible

`install.sh` also runs without a terminal. Then it prints no colors and doesn't run `chsh`, which would need a password. It finds Homebrew in `/opt/homebrew` or `/usr/local` even when it isn't on `PATH`. Every change it makes prints a line starting with `==>`, and a run that changes nothing ends with `No changes.`, so Ansible can report changes accurately. Run it as the user being set up, and set the login shell as root:

```yaml
- name: Install git, zsh and curl
  become: true
  ansible.builtin.package:
    name: [git, zsh, curl]

- name: Clone dotfiles
  ansible.builtin.git:
    repo: https://github.com/phearnot/dotfiles.git
    dest: "{{ ansible_env.HOME }}/.local/share/dotfiles"
    version: master

- name: Install dotfiles
  ansible.builtin.command: "{{ ansible_env.HOME }}/.local/share/dotfiles/install.sh"
  register: dotfiles_install
  changed_when: "'No changes.' not in dotfiles_install.stdout"

- name: Make zsh the login shell
  become: true
  ansible.builtin.user:
    name: "{{ ansible_user_id }}"
    shell: "{{ '/bin/zsh' if ansible_os_family == 'Darwin' else '/usr/bin/zsh' }}"
```

## Environment variables

| Variable | Put it in |
| --- | --- |
| The same on every machine | `.zshrc` in this repo |
| Host-specific values and secrets | `~/.zshrc.local` (not in the repo, git-ignored). `.zshrc` sources it last, so it can override shared values. |
| Needed by non-interactive zsh too (`ssh host cmd`, cron, scripts) | `~/.zshenv` (per machine; keep it small) |

Set `PATH` in `.zshrc`, not `.zshenv`: on macOS, `/etc/zprofile` reorders PATH after `.zshenv` runs. Apps started from the Dock or Finder don't see any of these variables.

## Git

`gitconfig` holds the shared aliases, the `ol` log format and IDEA colors for log, diff, status, branch and grep. Git reads `~/.gitconfig` after it, so that file is the local override. The shared file sets `user.name` and `user.email`; everything about signing is per host in `~/.gitconfig`: `user.signingkey`, `commit.gpgsign` and, on macOS, `gpg.ssh.program` (1Password's `op-ssh-sign`). On Linux, git signs through the SSH agent in `$SSH_AUTH_SOCK` (forwarded by OrbStack, started by the desktop session, or forwarded with `ssh -A`); without an agent, set `user.signingkey` to the private key file, e.g. `~/.ssh/id_ed25519`. The installer writes these as a commented-out block to fill in. `git config --global` writes there as well, never to the repo. In git config, quote any value containing a hex color: an unquoted `#` starts a comment.

`gitignore` is the global ignore list, which git reads from `~/.config/git/ignore`. It covers macOS and Linux file manager clutter, editor files, `.env` files, and build and cache output for Java, Scala, Rust, Node.js and Python. `.idea/` and `build/` are ignored entirely: to commit IntelliJ settings or a real `build/` folder in some repo, use `git add -f` or a `!` rule in that repo's `.gitignore`. Other generic folder names such as `dist/`, `out/` and `bin/` are left out, because some repos keep real files in them; add those per repo. Files git already tracks stay tracked. To see which rule ignores a file, run `git check-ignore -v <file>`.

## tmpsh

`tmpsh [file|dir|url]...` opens a shell in a new temporary directory with copies of the given files and downloads of the given URLs; `$T` holds its path. The directory is deleted when you exit that shell, including when the terminal window is closed. The prompt shows `tmp` while you're in it. Copy anything you want to keep out first. `install.sh` links it to `~/.local/bin/tmpsh`.

## Editor

On macOS, `EDITOR` and `VISUAL` are `subl -w` when Sublime Text is installed; `.zshrc` adds its `subl` to PATH.

`IDEA Light.sublime-color-scheme` is a Sublime Text 4 color scheme with the `Light.icls` colors; each variable in it names the IntelliJ attribute it comes from. When Sublime Text is installed, `install.sh` links it and `Preferences.sublime-settings` (which selects it) into `Packages/User`, backing up existing preferences like the other files. Settings you change in Sublime then go to the repo's copy. Sublime highlights from syntax alone, so colors that IntelliJ takes from code analysis, such as italics for static members or the colors for unused symbols, don't appear.

## Requirements

A truecolor terminal. Terminal.app supports 24-bit color on macOS 26 and later. To check, run this; the bar should be a smooth red-to-green gradient:

```sh
awk 'BEGIN { for (i = 0; i < 128; i++) printf "\033[48;2;%d;%d;0m ", 255 - i*2, i*2; print "\033[0m" }'
```

## Color roles

| IntelliJ role | `Light.icls` attribute | RGB | Used for |
| --- | --- | --- | --- |
| Editor text | `TEXT` | `#080808` | default text, files, brackets |
| Keyword | `DEFAULT_KEYWORD` | `#0033B3` | keywords, commands, directories, prompt, fzf matches |
| Instance field | `DEFAULT_INSTANCE_FIELD` | `#871094` | variables, options, symlinks, jq keys, grep file names |
| String | `DEFAULT_STRING` | `#067D17` | strings, executables, success prompt |
| Number | `DEFAULT_NUMBER` | `#1750EB` | numbers, jq numbers, grep line numbers |
| Comment | `DEFAULT_LINE_COMMENT` | `#8C8C8C` | grep separators |
| Unknown file status | `FILESTATUS_UNKNOWN` | `#B23247` | errors, broken symlinks, failure prompt |
| Annotations | `ANNOTATIONS_COLOR` | `#5A5D6B` | muted text, fzf info, special files |
| Caret row line number | `LINE_NUMBER_ON_CARET_ROW_COLOR` | `#767A8A` | shell comments, autosuggestions (easier to read than `#8C8C8C`) |
| Selection | `SELECTION_BACKGROUND` | `#A6D2FF` | fzf current line, paired brackets |
| Search result | `TEXT_SEARCH_RESULT_ATTRIBUTES` | black on `#FCD47E` | grep matches |

## Notes

- ugrep truncates each `GREP_COLORS` value after 25 characters. The grep match color therefore uses `38;5;16` (exact black) instead of `38;2;0;0;0`.
- The Starship palette remaps the standard color names. The modules whose default styles use 256-color indexes or hex values are overridden one by one in `starship.toml`.

## License

`Light.icls` is based on the IntelliJ Light color scheme from [IntelliJ IDEA Community Edition](https://github.com/JetBrains/intellij-community), © JetBrains, licensed under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0). IntelliJ IDEA is a trademark of JetBrains; this project is not affiliated with JetBrains.
