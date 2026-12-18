To add nvim configs to the pc use the following command:

`
ln -s ~/my_configs/nvim/ ~/.config/
`

If there is a previous installation delete the cache before launching nvim again
`
rm -rf ~/.local/share/nvim
`

To add the zshrc use the following command:
`cp backup.zshrc ~/.zshrc`

## macOS

To set up a fresh Mac (Ghostty, Zellij, Oh My Zsh + Spaceship, Neovim with Elixir), follow [MACOS_SETUP.md](MACOS_SETUP.md).
