#!/bin/bash
# on INSTALL do
# Run pacman -Syuu. Follow the instructions. Repeat this step until it says there are no packages to update.
# Then install packages we want
pacman -S --noconfirm --needed p7zip autoconf automake bison git libtool make patch pkgconfig tar wget svn zip unzip gettext gettext-devel sshpass libreadline libiconv libarchive libgpgme libcurl ncurses libintl texinfo
