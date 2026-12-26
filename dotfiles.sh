#!/bin/bash

set -e

DOTFILES_DIR="$(dirname "$(readlink --canonicalize "$0")")"

install_repositories() {
    local changes

    local sources_src="$DOTFILES_DIR/ROOT/etc/apt/sources.list.d"
    local sources_dst="/etc/apt/sources.list.d"
    for file in "$sources_src"/*.sources; do
        local filename="${file##*/}"
        if ! cmp -s "$file" "$sources_dst/$filename"; then
            echo "dotfiles: - $filename"
            changes=true

            sudo cp "$file" "$sources_dst"
        fi
    done

    if [ "$changes" = "true" ]; then
        sudo apt-get update --quiet=2
    fi
}

install_software() {
    local installed
    installed=$(
        dpkg-query --show --showformat='${binary:Package}\n' \
        | cut --delimiter ':' --fields '1' \
        | LC_ALL=C sort --unique
    )

    local to_install
    to_install=$(
        LC_ALL=C comm -13 <(cat <<< "$installed") "$DOTFILES_DIR/software.list"
    )

    local to_remove
    to_remove=$(
        LC_ALL=C comm -12 <(cat <<< "$installed") "$DOTFILES_DIR/software.remove.list"
    )

    if [ -z "$to_install" ] && [ -z "$to_remove" ]; then
        return
    fi

    echo "dotfiles: - install: $(tr '\n' ' ' <<< $to_install)"
    echo "dotfiles: - remove:  $(tr '\n' ' ' <<< $to_remove)"

    sudo apt-get update --quiet=2

    if [ "$to_remove" ]; then
        echo $to_remove | xargs sudo apt-get --assume-yes remove
        sudo apt-get --assume-yes autoremove
        echo $to_remove | xargs sudo dpkg --purge
    fi

    echo $to_install | xargs sudo apt-get --assume-yes install
}

install_configurations() {
    local include=". <(cat $HOME/.bashrc.d/*)"
    if ! grep --fixed-strings --quiet "$include" "$HOME/.bashrc"; then
        echo -e "\n$include" >> "$HOME/.bashrc"
    fi

    # The default limits truncate the history file before history.sh is read.
    sed --in-place --follow-symlinks --regexp-extended \
        's/^(HISTSIZE|HISTFILESIZE)=/#&/' "$HOME/.bashrc"

    cp --no-target-directory --recursive "$DOTFILES_DIR/HOME" "$HOME"
    . <(cat $HOME/.bashrc.d/*)
}

if [ "$1" != "--skip-update" ]; then
    # make sure the script itself is update-to-date
    echo "dotfiles: update dotfiles"

    pushd "$DOTFILES_DIR" > /dev/null
    git fetch
    if [ "$(git rev-parse master)" == "$(git rev-parse origin/master)" ]; then
        echo "dotfiles: already up to date"
        exit
    fi
    git merge --ff-only
    popd > /dev/null

    # rerun the script which itself may have been updated
    exec "$0" --skip-update
fi

echo "dotfiles: install new repositories"
install_repositories
unset -f install_repositories

echo "dotfiles: install new software"
install_software
unset -f install_software

echo "dotfiles: install new configurations"
install_configurations
unset -f install_configurations

echo "dotfiles: run custom scripts"
for script in "$DOTFILES_DIR/custom/"*; do
    echo "dotfiles: - ${script##*/}"
    bash "$script"
done

echo "dotfiles: all done"
