#!/bin/bash

set -xeuo pipefail

DATADIR="/workspace/.vscode-server"

if [ ! -d "$DATADIR" ]; then
  mkdir -p ${DATADIR}
  /usr/bin/sudo chown $UID:$UID ~/.gitconfig
  /usr/bin/sudo chown $UID:$UID ~/.bash_aliases
fi

ln -s ${DATADIR} ~/.vscode-server
/usr/bin/sudo -n -E /usr/sbin/sshd -D -e
