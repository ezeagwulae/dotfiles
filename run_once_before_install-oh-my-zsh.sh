#!/bin/sh
set -eu

install_dir="$HOME/.oh-my-zsh"

if [ -f "$install_dir/oh-my-zsh.sh" ]; then
    exit 0
fi

if [ -e "$install_dir" ]; then
    printf '%s\n' "Oh My Zsh exists at $install_dir but oh-my-zsh.sh is missing." >&2
    printf '%s\n' "Move or repair that directory, then run chezmoi apply again." >&2
    exit 1
fi

git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$install_dir"
