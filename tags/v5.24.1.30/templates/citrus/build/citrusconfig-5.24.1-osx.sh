# example replacement values which depend on the
# Mac OS X target we are buiding for
# export CITRUSSDK=/Developer/SDKs/MacOSX10.6.sdk
# export CITRUSPREFIX= from environment
# export CITRUSMINVERSION=10.4
# export CITRUSARCHES=-arch ppc -arch i386
# export CITRUSGCC=gcc-4.0
# export CITRUSCPP=g++-4.0
# CITRUSDEFINES = '-Dusethreads -Duseithreads'
# and on 64 bit ' -Duse64bitall' is added

./Configure -ders \
CITRUSDEFINES \
-Dusethreads \
-Duseithreads \
-Uinstallusrbinperl \
-Ulocincpth= \
-Uloclibpth= \
-Ud_poll \
-Ui_poll \
-Ui_libutil \
-Accflags="-DUSE_SITECUSTOMIZE -Duselargefiles" \
-Accflags=-DPERL_RELOCATABLE_INCPUSH \
-Dprefix=$CITRUSPREFIX \
-Dprivlib=$CITRUSPREFIX/lib \
-Darchlib=$CITRUSPREFIX/lib \
-Dsiteprefix=$CITRUSPREFIX/site \
-Dsitelib=$CITRUSPREFIX/site/lib \
-Dsitearch=$CITRUSPREFIX/site/lib \
-Dvendorprefix=$CITRUSPREFIX/vendor \
-Dvendorlib=$CITRUSPREFIX/vendor/lib \
-Dvendorarch=$CITRUSPREFIX/vendor/lib \
-Dsed=/usr/bin/sed \
-Duseshrplib \
-Dcf_by=CitrusPerl \
-Dcf_email=support@citrusperl.org

