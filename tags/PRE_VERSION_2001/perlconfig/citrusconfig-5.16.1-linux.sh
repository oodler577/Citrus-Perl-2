# export CITRUSPREFIX= from environment
# replace CITRUSDEFINES= when written
# CITRUSDEFINES = '-Dusethreads -Duseithreads'
# and on 64 bit Linux ' -Duse64bitall' is added

./Configure -ders \
-Dcc=gcc \
-Uinstallusrbinperl \
-Ulocincpth= \
-Uloclibpth= \
CITRUSDEFINES \
-Accflags=-DUSE_SITECUSTOMIZE \
-Accflags=-DPERL_RELOCATABLE_INCPUSH \
-Accflags=-fno-merge-constants \
-Duselargefiles \
-Dprefix=${CITRUSPREFIX} \
-Dprivlib=${CITRUSPREFIX}/lib \
-Darchlib=${CITRUSPREFIX}/lib \
-Dsiteprefix=${CITRUSPREFIX}/site \
-Dsitelib=${CITRUSPREFIX}/site/lib \
-Dsitearch=${CITRUSPREFIX}/site/lib \
-Dvendorprefix=${CITRUSPREFIX}/vendor \
-Dvendorlib=${CITRUSPREFIX}/vendor/lib \
-Dvendorarch=${CITRUSPREFIX}/vendor/lib \
-Dsed=/bin/sed \
-Duseshrplib \
-Dcf_by=CitrusPerl \
-Dcf_email=support@citrusperl.org

