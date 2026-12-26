#!/bin/bash

FILE="$HOME/.gitconfig.user"

if [ -f "$FILE" ]; then
    exit
fi

read -rp "gitconfig: enter user name: " name
read -rp "gitconfig: enter user email: " email

git config --file "$FILE" user.name "$name"
git config --file "$FILE" user.email "$email"
