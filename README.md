# NwLinux 0.0.1 Beta

A lightweight and attractive Linux distribution based on **Debian 13 “trixie”**: the standard Debian kernel, **systemd**,
a modified **KDE Plasma**, the **Calamares** installer, and the **Nw Tools** utility suite.
Packages: **apt** + **Flatpak** + **pacman** (in an isolated root, see `docs/GUIDE.md`).

## Where to Install

Click Releases, then follow the link

## Nw Tools

`nwiso` - ISO files
`nwsandbox` - disposable terminal
`nwupdate` - updates
`nwclean` - cleanup
`nwbackup` - backups
`nwinfo` - system information
`nwpac` - pacman
`nwapp` - install applications
`NwLinux` - version and links
`nwpet` - pet (NwFoxi)

## Installation

Not recommended for a real PC (adapter drivers may not work; test with live boot first)

### Virtual Machine
1. Install the ISO
2. Create a virtual machine; name it ‘NwLinux’
3. Select: 4 GB RAM, 2–4 CPUs, 20 GB disk space, 16+ MB VRAM, disable 3D acceleration, VBoxSVGA
4. Start the virtual machine
### Physical PC
1. Install the ISO
2. Burn it to a USB drive (Rufus, Ventoy)
3. Insert the USB drive into the PC
4. Restart and press DEL/F2 (there may be another way to access the Boot Menu)
5. Select the USB drive
6. Boot from it
7. Make sure you have an internet connection
8. If the internet is working and you want to install the OS, click “Install NwLinux”
9. Select a disk; you can install it next to Windows (or Linux)
10. Click “Install,” then reboot 

Warning: Beta or 0.0.X versions may be buggy or unstable. Stay in liveboot until a stable version is released.