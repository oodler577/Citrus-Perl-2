# example replacement values which depend on the
# Mac OS X target we are buiding for
# export CITRUSSDK=/Developer/SDKs/MacOSX10.6.sdk
# export CITRUSPREFIX= from environment
# export CITRUSMINVERSION=10.4
# export CITRUSARCHES=-arch ppc -arch i386
# export CITRUSGCC=gcc-4.0
# export CITRUSCPP=g++-4.0

./Configure -ders \
-Dcc=$CITRUSGCC \
-Dld=$CITRUSCPP \
-Dusethreads \
-Duseithreads \
-Uinstallusrbinperl \
-Ulocincpth= \
-Uloclibpth= \
-Ud_poll \
-Ui_poll \
-Ui_libutil \
-Aldflags="-Wl,-search_paths_first" \
-Alddlflags="-Wl,-search_paths_first" \
-Accflags="$CITRUSARCHES" \
-Aldflags="$CITRUSARCHES" \
-Alddlflags="$CITRUSARCHES" \
-Accflags="-B$CITRUSSDK/usr/include/gcc -B$CITRUSSDK/usr/lib/gcc -isystem $CITRUSSDK/usr/include -F$CITRUSSDK/System/Library/Frameworks -mmacosx-version-min=$CITRUSMINVERSION" \
-Aldflags="-Wl,-syslibroot,$CITRUSSDK -mmacosx-version-min=$CITRUSMINVERSION $CITRUSLDFLAGS" \
-Alddlflags="-Wl,-syslibroot,$CITRUSSDK -mmacosx-version-min=$CITRUSMINVERSION $CITRUSLDFLAGS" \
-Accflags="-DUSE_SITECUSTOMIZE -Duselargefiles" \
-Accflags=-DPERL_RELOCATABLE_INCPUSH \
-Accflags="-fno-merge-constants" \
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

