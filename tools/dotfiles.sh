#!/usr/bin/env bash
# shellcheck disable=SC2329
# tools/dotfiles.sh

register dotfiles "Personal dotfiles: clone the repository (HTTPS) and symlink files into \$HOME"

DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/azrilpramudia/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"

# "repository source|destination relative to $HOME"
DOTFILE_LINKS=(
  "bash/.bashrc|.bashrc"
  "zsh/zshrc|.zshrc"
  "config/gitconfig|.gitconfig"
  "nano/.nanorc|.nanorc"
  "tmux/.tmux.conf|.tmux.conf"
  "vim/.vimrc|.vimrc"
  "starship/starship.toml|.config/starship.toml"
  "config/rofi|.config/rofi"
  "kitty/kitty.conf|.config/kitty/kitty.conf"
  "kitty/current-theme.conf|.config/kitty/current-theme.conf"
  "kitty/tab_bar.py|.config/kitty/tab_bar.py"
  "picom/picom.conf|.config/picom/picom.conf"
)

install_dotfiles() {
  have git || pkg_install git

  if [ -d "$DOTFILES_DIR/.git" ]; then
    if [ -n "$(git -C "$DOTFILES_DIR" status --porcelain)" ]; then
      warn "Local changes found in $DOTFILES_DIR; skipping git pull"
    else
      run git -C "$DOTFILES_DIR" pull --ff-only
    fi
  elif [ -e "$DOTFILES_DIR" ]; then
    warn "$DOTFILES_DIR already exists but is not a Git repository"
    return 1
  else
    log "Clone $DOTFILES_REPO"
    run git clone "$DOTFILES_REPO" "$DOTFILES_DIR"
    log "The remote uses HTTPS. If your SSH key is ready, switch it with: git -C $DOTFILES_DIR remote set-url origin git@github.com:azrilpramudia/dotfiles.git"
  fi

  local entry src dst failed=0

  # On a dry run with no local clone, print the plan only.
  if [ "$DRY_RUN" = 1 ] && [ ! -d "$DOTFILES_DIR" ]; then
    for entry in "${DOTFILE_LINKS[@]}"; do
      printf '\033[0;36m[dry-run]\033[0m link %s -> ~/%s\n' "${entry%%|*}" "${entry#*|}"
    done
    return 0
  fi

  for entry in "${DOTFILE_LINKS[@]}"; do
    src="${entry%%|*}"
    dst="${entry#*|}"
    link_file "$DOTFILES_DIR/$src" "$HOME/$dst" || failed=1
  done

  [ "$failed" = 0 ] || { warn "Some symlinks failed"; return 1; }
  ok "Dotfiles installed. Existing configuration (if any) was moved to $BACKUP_DIR"
}