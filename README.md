# BUILDER-IMAGE

The repository contains the code needed to build a container to support the work of developers. It includes the necessary libraries and tools. Image has built-in access to the docker engine of the machine on which it will be built/run. This version in addition to access via ssh also has the option of connecting via a browser and using a graphical user interface. PyCharm and Visual Studio Code are installed by default.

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
  - noVNC port (*-p 6080:6080* )
- in file .gitconfig (your name, e-mail and git alias preferences)
- if file .bash_aliases (your favourite bash aliases)

## Image building

```bash
./build_image.sh
```

## Running the container

```bash
./run_image.sh
```

## Notes

Once the container is running, you can access it by running the command

```bash
CONTAINER_IP=$(docker inspect -f '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' haf-builder)

ssh haf_admin@${CONTAINER_IP}
```

or open your browser, type address:

```txt
http://ip_where_the_container_is_running:6080
```

### Notes for VSC/PyCharm users

You can use a plugin for **VSC** called *Remote - SSH* to connect to the container.

When you run the container for the first time, it creates a folder named .vscode-server in */workspace* and links it symbolically to your home directory (*/home/haf-admin/.vscode-server*) - this allows you to keep installed plugins and settings in case the container crashes. On restart or reboot, the container will recognize that it already has such a folder and use its contents. Do not delete it unless you know what you are doing ;)

Access is best configured using the *~/.ssh/config* file example content below

```txt
Host container
  HostName 172.16.0.12
  User haf_admin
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
sshfs -o uid=$UID,gid=$GROUPS,allow_other,default_permissions,IdentityFile=~/.ssh/id_rsa haf_admin@172.16.0.12:/workspace/ ~/external/

```

Where: *container* is predefined in *~/.ssh/config* connection

From now on, you can use sshfs to access a submapped resource provided by a container just like a local file system.

#### How to & Q/A

**Q:** What should I do at the beginning?
**A:** Change the default password for your user (you will need it if you use the Lock screen option) to unlock the session, and change the default password for access after connecting via noVNC. You can find the answer how to do this below. You can also use some "strong password" when building the container. You can find the appropriate option in Dockerfile.bulder(*ARG DEFAULT_PASSWORD=........*)

**Q:** How to change password for my user?
**A:** Log in using ssh to the container type **passwd** command

**Q:** How to change password for noVNC access?
**A:** Log in using ssh to the container go to the **.vnc** directory and type the **vncpasswd** command. Enter the password, confirm by typing it again, and when asked for the view-only password, press 'n'

**Q:** What is the best/safest way to end a session via noVNC?
**A:** Click **disconnect** from noVNC menu and/or close browser tab, or  click **Lock the screen** from Mate menu (left upper corner) and/or close browser tab

**Q:** I clicked *End the current session* or *Turn off device* from the Mate menu and cannot log in via noVNC to the GUI. What should I do?
**A:** Login via ssh to container and type: **vncserver -rfbport 5900 -geometry 1920x1080 -depth 24 -verbose -localhost no -autokill no &**
