# macOS setup — agent runbook

Steps to rebuild this terminal + editor setup on a fresh Mac (Apple Silicon):
**Ghostty → Zellij → zsh (Oh My Zsh + Spaceship) → Neovim (NvChad) with Elixir support.**

Written for an agent to execute top to bottom. Each step has a **Check** that must pass
before moving on. Rules:

- Never delete an existing file in `~` or `~/.config`: move it to `<name>.bak` first, and
  tell the user what was backed up.
- Ask the user before anything that needs their password (installing Homebrew), their
  identity (git name/email) or their judgement (versions, overwriting their config).
- Commands assume the repo is cloned at `~/Documents/nvim_config`. If it lives elsewhere,
  set `REPO` accordingly and use it everywhere below.

```bash
REPO=~/Documents/nvim_config
```

---

## 0. Prerequisites

1. **Xcode command line tools** (git, make, a C compiler):
   ```bash
   xcode-select -p || xcode-select --install
   ```
   `--install` opens a macOS dialog: the user must click through it.
2. **Homebrew** — if `/opt/homebrew/bin/brew` is missing, ask the user to install it from
   https://brew.sh (the installer asks for their password). Then, for the current shell:
   ```bash
   eval "$(/opt/homebrew/bin/brew shellenv)"
   ```
3. **Clone the repo** on the `macos` branch:
   ```bash
   git clone -b macos git@github.com:AndreOA/nvim_config.git "$REPO"
   ```
4. **Git identity** — commits fail without it. Ask the user for their name and email; never
   guess:
   ```bash
   git config --global user.name  "<their name>"
   git config --global user.email "<their email>"
   ```

**Check:** `brew --version && git -C "$REPO" branch --show-current` prints a version and `macos`.

---

## 1. Install packages

```bash
brew install --cask ghostty font-code-new-roman-nerd-font
brew install zellij neovim ripgrep fd tree-sitter-cli node asdf
```

Notes:
- **Do not use Alacritty.** Its Homebrew cask is disabled (fails Gatekeeper). The repo's
  `alacritty/` folder is kept for Linux only.
- Do not install Elixir or Erlang with Homebrew — asdf manages them (step 5). Two copies
  cause version mismatches with the language server.
- `tree-sitter-cli` is required: nvim-treesitter's `main` branch compiles parsers with it.

**Check:** `ghostty`, `zellij`, `nvim`, `rg`, `fd`, `tree-sitter`, `asdf` all resolve:
```bash
ls /Applications/Ghostty.app && for t in zellij nvim rg fd tree-sitter node asdf; do command -v $t || echo "MISSING $t"; done
```

---

## 2. Link the configs

Each target in `~` must point at the repo, so edits in the repo apply directly. Back up
anything already there.

```bash
link() {  # link <repo path> <target>
  if [ -e "$2" ] && [ ! -L "$2" ]; then mv "$2" "$2.bak" && echo "backed up $2 -> $2.bak"; fi
  [ -L "$2" ] && rm "$2"
  ln -s "$1" "$2"
}
mkdir -p ~/.config
link "$REPO/ghostty"                   ~/.config/ghostty
link "$REPO/zellij"                    ~/.config/zellij
link "$REPO/nvim"                      ~/.config/nvim
link "$REPO/.zshrc"                    ~/.zshrc
link "$REPO/custom_themes/spaceship.zsh" ~/.spaceshiprc.zsh
```

**Check:** `ls -la ~/.config/ghostty ~/.config/zellij ~/.config/nvim ~/.zshrc ~/.spaceshiprc.zsh`
shows five symlinks into `$REPO`.

---

## 3. Machine-specific shell file: `~/.zshrc.local`

The repo's `.zshrc` sources `~/.zshrc.local` at the end. It is **not in git** and holds
things specific to this Mac. Create it if missing; it must start with the Homebrew line —
Zellij tabs open shells that don't inherit `PATH`, and without it every new tab prints
`command not found: brew`.

```bash
[ -f ~/.zshrc.local ] || cat > ~/.zshrc.local <<'EOF'
# Put Homebrew on PATH first (zellij tabs start shells without it).
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

# asdf shims (Elixir / Erlang versions per project)
export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"
EOF
```

If the user's old `~/.zshrc` was backed up in step 2 (`~/.zshrc.bak`), show them its
contents and ask which lines to move into `~/.zshrc.local` (work settings such as Docker /
Colima variables or extra `PATH` entries). Keep the Homebrew line first.

**Check:** `grep -q 'brew shellenv' ~/.zshrc.local && echo ok`

---

## 4. Oh My Zsh, Spaceship theme and plugins

Clone the repos directly — **don't** run the Oh My Zsh install script: it replaces
`~/.zshrc`, which is now the repo's symlink.

```bash
git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh
C=~/.oh-my-zsh/custom
git clone --depth=1 https://github.com/spaceship-prompt/spaceship-prompt.git "$C/themes/spaceship-prompt"
ln -sf "$C/themes/spaceship-prompt/spaceship.zsh-theme" "$C/themes/spaceship.zsh-theme"
git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git "$C/plugins/zsh-syntax-highlighting"
git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git     "$C/plugins/zsh-autosuggestions"
```

The `.zshrc` only loads go, rbenv, mise, cargo and nvm if they are installed, so missing
ones are fine.

**Check:** a new shell starts with no errors and loads Spaceship:
```bash
zsh -i -c 'echo "theme=$ZSH_THEME spaceship=${SPACESHIP_VERSION:-MISSING}"'
```

---

## 5. Elixir and Erlang via asdf

Ask the user which versions to use (the reference machine uses Elixir `1.19.4-otp-28` and
Erlang `28.3.1`; the Elixir build's `-otp-NN` must match the Erlang major version).

```bash
asdf plugin add erlang
asdf plugin add elixir
asdf install erlang 28.3.1          # compiles Erlang: takes several minutes
asdf install elixir 1.19.4-otp-28
asdf set -u erlang 28.3.1           # global defaults in ~/.tool-versions
asdf set -u elixir 1.19.4-otp-28
```

Without a global version, any project lacking its own `.tool-versions` fails with
"No version is set", and the language server, `mix format` and the prompt sections stop
working there.

**Check:**
```bash
asdf current erlang && asdf current elixir && elixir --version | tail -1
```

---

## 6. Neovim plugins and tools

Install plugins, the Elixir language server and parsers headlessly:

```bash
cd ~
nvim --headless "+Lazy! sync" +qa
nvim --headless "+MasonInstallAll" +qa
nvim --headless "+lua require('nvim-treesitter').install({'elixir','heex','eex'}):wait(300000)" +qa
```

What the config contains (no action needed, for reference):
- NvChad v2.5 base, plus conform (formatting), nvim-lint (Credo, only in projects whose
  `mix.exs` lists `:credo`), codecompanion, render-markdown.
- Elixir language server: **Expert**, installed by Mason, enabled in
  `nvim/lua/configs/lspconfig.lua` with nvim-lspconfig's defaults.
- `mix format` for elixir / heex / eex in `nvim/lua/configs/conform.lua`.
- No Go tooling (removed on purpose).
- The config loads `nvim/.env` if present (git-ignored). If codecompanion needs API keys,
  ask the user to create that file; never write secrets yourself.

**Testing gotcha:** NvChad loads LSP on its `User FilePost` event, which only fires once a
UI attaches. In `--headless` tests, fire it yourself or LSP will look disabled:
```lua
vim.api.nvim_exec_autocmds('User', { pattern = 'FilePost' }); vim.cmd('edit')
```

**Check:** Expert binary and parsers exist, and nvim starts without errors:
```bash
ls ~/.local/share/nvim/mason/bin/expert
ls ~/.local/share/nvim/site/parser | grep -E '^(elixir|heex|eex)\.so$'
nvim --headless "+lua vim.defer_fn(function() io.stdout:write(vim.fn.execute('messages')) vim.cmd('qa!') end, 4000)" 2>&1 | grep -iE 'error|E[0-9]{3,4}:' || echo "no errors"
```
Optional end-to-end check: in a throwaway Mix project with a `.tool-versions`, open a
`.ex` file (with the FilePost line above) and confirm `vim.lsp.get_clients()` contains
`expert` and `require('conform').format()` reformats the buffer.

---

## 7. Final check in Ghostty

Ask the user to quit and reopen Ghostty (`Cmd+Q`, then open it) and confirm:

1. Zellij starts automatically, with a compact tab bar at the top.
2. Font is CodeNewRoman Nerd Font with the Tokyo Night colors.
3. `Option+2` types `@` (both Option keys type characters; Option is **not** Alt).
4. `Cmd+Shift+T` opens a Zellij tab; `Cmd+←/→` switches tabs.
5. A new tab has no `command not found` errors.
6. Inside an Elixir project, the right side of the prompt shows the Elixir and OTP versions.
   They also appear at a repo root whose `mix.exs` lives in a subfolder, as long as the
   repo's `.tool-versions` lists elixir.

---

## Design decisions (don't "fix" these)

| Decision | Why |
|---|---|
| `macos-option-as-alt = false` in Ghostty | The user types `@`, `[`, `{` with Option. Side effect: Zellij's `Alt+…` shortcuts don't work; use the mode keys (`Ctrl+p`, `Ctrl+t`, …). |
| Zellij tab shortcuts on `Super` (Cmd) + Ghostty `unbind` lines | Cmd reaches Zellij only through the kitty keyboard protocol, and only if Ghostty doesn't claim the key first. Only tab shortcuts use Cmd: Cmd+Q/H/C/N stay with macOS. |
| `command = /opt/homebrew/bin/zellij` (full path) | Apps launched from the Dock don't get the shell's `PATH`. |
| Custom `spaceship_elixir` and `spaceship_otp` sections | The built-in elixir section only checks the current folder and the built-in erlang section only appears in rebar projects. Both custom ones run synchronously; the OTP one didn't render when async. |
| Global `~/.tool-versions` is ignored when detecting an Elixir project | Otherwise the versions would show in every folder under `~`. |
| `~/.zshrc.local` outside git | Machine-specific paths and work settings stay off GitHub. |

## Files in the repo

| Path | Linked to | Purpose |
|---|---|---|
| `ghostty/config` | `~/.config/ghostty` | Terminal: font, colors, Zellij on launch, Cmd unbinds |
| `zellij/config.kdl`, `zellij/layouts/` | `~/.config/zellij` | Panes/tabs, keybindings, compact layout |
| `.zshrc` | `~/.zshrc` | Oh My Zsh, plugins, optional tools, sources `~/.zshrc.local` |
| `custom_themes/spaceship.zsh` | `~/.spaceshiprc.zsh` | Prompt layout and the custom Elixir/OTP sections |
| `nvim/` | `~/.config/nvim` | NvChad config with Elixir support |
| `alacritty/` | — | Linux only; not used on macOS |
