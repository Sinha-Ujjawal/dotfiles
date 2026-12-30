#!/usr/bin/env bash

set -e

# 1. Automatically find the dotfiles directory relative to this script
DOTFILES_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "===================================================="
echo " DOTFILES SETUP 2026"
echo " Detected source: $DOTFILES_DIR"
echo "===================================================="

# Function to display commands and ask for confirmation
confirm_and_link() {
    local source="$1"
    local target="$2"
    local is_dir="$3"

    # Check if the target is already a symlink pointing to the correct source
    if [[ -L "$target" ]]; then
        local current_link
        current_link=$(readlink "$target")
        if [[ "$current_link" == "$source" ]]; then
            echo "SKIPPED: $target is already correctly linked to $source."
            return 0
        fi
    fi

    echo ""
    echo "Task: Link $target"
    echo "Commands to be executed:"

    if [ "$is_dir" = true ]; then
        echo "  rm -rf $target"
        echo "  mkdir -p $(dirname "$target")"
        echo "  ln -s $source $target"
    else
        echo "  rm $target"
        echo "  mkdir -p $(dirname "$target")"
        echo "  ln -s $source $target"
    fi

    read -r -p "Execute these commands? (y/n): " choice

    case "$choice" in
        [Yy]* )
            if [ "$is_dir" = true ]; then rm -rf "$target"; else rm -f "$target"; fi
            mkdir -p "$(dirname "$target")"
            ln -s "$source" "$target"
            echo "DONE."
            ;;
        * )
            echo "SKIPPED."
            ;;
    esac
}

append_if_missing() {
    local file="$1"
    local content="$2"

    usage() {
        echo "Usage append_if_missing <file> <content>"
    }

    if [[ -z "$file" ]]; then
        usage
        echo "<file> not provided!"
        return 69
    fi
    if [[ -z "$content" ]]; then
        usage
        echo "<content> not provided!"
        return 69
    fi

    # Check if the file exists; if not, create it or handle error
    if [[ ! -f "$file" ]]; then
        touch "$file"
    fi

    echo "Appending to $file"

    # Use grep to search for the exact content
    # -F: Interpret pattern as a fixed string (not a regex)
    # -x: Match the whole line(s)
    # -q: Quiet mode (don't output anything)
    # -z: Treat input as a set of lines terminated by null, allowing multi-line matching
    if ! grep -FqzZ "$content" "$file"; then
        read -r -p "Proceed? (y/n): " choice
        case "$choice" in
            [Yy]* )
                # Ensure the file ends with a newline before appending to avoid joining lines
                [[ -s "$file" && -n "$(tail -c1 "$file")" ]] && echo "" >> "$file"

                echo -e "$content" >> "$file"
                echo "Content appended to $file."
                ;;
             *)
                echo "SKIPPED."
                ;;
        esac
    else
        echo "SKIPPED."
    fi
}

remove_if_present() {
    local path=$1

    if [[ -z "$path" ]]; then
        echo "Usage: remove_if_present <path>"
        echo "<path> not provided!"
        return 69
    fi

    if [[ -f "$path" || -d "$path" ]]; then
        echo "Remove $path"
        read -r -p "Proceed? (y/n): " choice
        case "$choice" in
            [Yy]* )
                rm -rf "$path"
                ;;
             *)
                echo "SKIPPED."
                ;;
        esac
    fi
}

# --- Execution Steps ---

# Creating/Adding $HOME/bin to $PATH
if [[ ! -f "$HOME/bin" ]]; then
    mkdir -p "$HOME/bin"
fi

# Setup yank and yank-overflow
remove_if_present "$HOME/bin/yank"
remove_if_present "$HOME/bin/yank-overflow"
ln -s "$DOTFILES_DIR/yank.sh" "$HOME/bin/yank"
chmod +x "$HOME/bin/yank"
ln -s "$DOTFILES_DIR/yank-overflow.sh" "$HOME/bin/yank-overflow"
chmod +x "$HOME/bin/yank-overflow"

# Vim and Neovim config
confirm_and_link "$DOTFILES_DIR/.vimrc" "$HOME/.vimrc" false
for customSnippetFilePath in "$DOTFILES_DIR/.vim/custom-snippets"/*; do
    customSnippetFileName=$(basename "$customSnippetFilePath")
    confirm_and_link "$customSnippetFilePath" "$HOME/.vim/snippets/$customSnippetFileName" false
done
confirm_and_link "$DOTFILES_DIR/.vim/colors" "$HOME/.vim/colors" true
confirm_and_link "$DOTFILES_DIR/.vim/pack" "$HOME/.vim/pack" true
confirm_and_link "$DOTFILES_DIR/.config/nvim" "$HOME/.config/nvim" true

# Screen config
confirm_and_link "$DOTFILES_DIR/.screenrc" "$HOME/.screenrc" true

# Tmux config
confirm_and_link "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf" false
confirm_and_link "$DOTFILES_DIR/.tmux" "$HOME/.tmux" true

# Aider config
confirm_and_link "$DOTFILES_DIR/.aider.conf.yml" "$HOME/.aider.conf.yml" false

# Gdb config
confirm_and_link "$DOTFILES_DIR/.config/gdb" "$HOME/.config/gdb" true
confirm_and_link "$DOTFILES_DIR/.config/gdb/gdbinit" "$HOME/.gdbinit" true

# Hyperland and Waybar Config
confirm_and_link "$DOTFILES_DIR/.config/hypr" "$HOME/.config/hypr" true
confirm_and_link "$DOTFILES_DIR/.config/waybar" "$HOME/.config/waybar" true

# i3 Config
confirm_and_link "$DOTFILES_DIR/.config/i3" "$HOME/.config/i3" true
confirm_and_link "$DOTFILES_DIR/.config/i3blocks" "$HOME/.config/i3blocks" true

# .gf2
confirm_and_link "$DOTFILES_DIR/.config/kitty" "$HOME/.config/kitty" true

# cspell config
confirm_and_link "$DOTFILES_DIR/.config/cspell" "$HOME/.config/cspell" true

# ctags config
confirm_and_link "$DOTFILES_DIR/.config/ctags" "$HOME/.config/ctags" true

# Inputrc, Bashrc and Zshrc config
if [[ ! -f "$HOME/.inputrc" ]]; then
    touch "$HOME/.inputrc"
fi
append_if_missing "$HOME/.inputrc"  "\$include $DOTFILES_DIR/.rc.files/.inputrc"
append_if_missing "$HOME/.bashrc" "source \"$DOTFILES_DIR/.rc.files/.bashrc\""
append_if_missing "$HOME/.zshrc"  "source \"$DOTFILES_DIR/.rc.files/.zshrc\""

# .gitconfig settings
confirm_and_link "$DOTFILES_DIR/.gitconfig" "$HOME/.gitconfig" false

# .gf2
confirm_and_link "$DOTFILES_DIR/.config/gf2_config.ini" "$HOME/.config/gf2_config.ini" false

# xdg-desktop-portal config
confirm_and_link "$DOTFILES_DIR/.config/xdg-desktop-portal" "$HOME/.config/xdg-desktop-portal" true

# mimeapps.list
confirm_and_link "$DOTFILES_DIR/.config/mimeapps.list" "$HOME/.config/mimeapps.list" false

# Dockerfile.vim
echo "Installing Dockerfile.vim"
cd $DOTFILES_DIR/Dockerfile.vim/
make install
cd -

# JJ config
confirm_and_link "$DOTFILES_DIR/.config/jj" "$HOME/.config/jj" true

echo ""
echo "Setup process finished."

set +e
