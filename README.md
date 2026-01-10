# BUILDER-IMAGE

The repository contains the code needed to build a container to support the work of developers. It includes the necessary libraries and tools. Image has built-in access to the docker engine of the machine on which it will be built/run.

## Cloning a repository

```bash
git clone  git@gitlab.syncad.com:hive/builder-image.git

cd builder-image
```

### Settings customization

- copy your public key to *authorized_keys* file
- in the file *run_image.sh*
  - container name ( *--name haf-builder* )
  - mapping folder ( *-v /storage1/data:/workspace* )
  - ssh port ( *-p 2023:22* )
- in file .gitconfig (your name, e-mail and git alias preferences)
- if file .bash_aliases (your favourite bash aliases)

## Image building

```bash
./build_image.sh
```

With dotfiles (zsh, p10k, etc.):
```bash
./build_image.sh --dotfiles
```

## Versioning

Image name: `mzebrak-development:haf-ci-base-ubuntu24.04-11-mz2`

Tag format: `haf-ci-base-<base-version>-mz<custom-version>`

- `haf-ci-base-ubuntu24.04-11` - version of the base HAF image (`ci-base-image` from GitLab registry)
- `mz2` - custom image version (increment when making changes)

Examples:
- New HAF base image: `haf-ci-base-ubuntu24.04-12-mz2`
- Custom changes: `haf-ci-base-ubuntu24.04-11-mz2`

## Running the container

```bash
./run_image.sh
```

## Notes

Once the container is running, you can access it by running the command

```bash
CONTAINER_IP=$(docker inspect -f '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' haf-builder)

ssh dmzebrak@${CONTAINER_IP}
```

### Notes for VSC/PyCharm users

You can use a plugin for **VSC** called *Remote - SSH* to connect to the container.

When you run the container for the first time, it creates a folder named .vscode-server in */workspace* and links it symbolically to your home directory (*/home/haf-admin/.vscode-server*) - this allows you to keep installed plugins and settings in case the container crashes. On restart or reboot, the container will recognize that it already has such a folder and use its contents. Do not delete it unless you know what you are doing ;)

Access is best configured using the *~/.ssh/config* file example content below

```txt
Host container
  HostName 172.16.0.12
  User dmzebrak
  Port 2023
  IdentityFile ~/.ssh/id_rsa
```

Connecting from within **VSC** - press *Ctrl-Shift-p* and type *remote ssh*, select option *Remote SSH: Connect to host...* and choice your previously defined connection(*container*).

#### Using sshfs

SSHFS (SSH File System) is a client for mounting a file system located on a remote machine onto your local system through an SSH connection. This option will be useful for users of PyCharm's free version, as it does not have the ability to edit through an SSH connection like VSC. VSC users can also use this method instead of the plugin mentioned above.

```bash
sudo apt update

sudo apt install sshfs

sudo vim /etc/fuse.conf (uncomment this option ->  #user_allow_other)

mkdir ~/extrernal

sshfs -o uid=$UID,gid=$GROUPS,allow_other,default_permissions container:/workspace/ ~/external/
```

or

```bash
sshfs -o uid=$UID,gid=$GROUPS,allow_other,default_permissions,IdentityFile=~/.ssh/id_rsa dmzebrak@172.16.0.12:/workspace/ ~/external/

```

Where: *container* is predefined in *~/.ssh/config* connection

From now on, you can use sshfs to access a submapped resource provided by a container just like a local file system.
