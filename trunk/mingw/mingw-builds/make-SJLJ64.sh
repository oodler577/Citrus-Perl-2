#!/bin/bash

./build --mode=gcc-4.9.1 \
 --arch=x86_64 \
 --rt-version=v3 \
 --rev=4 \
 --enable-languages=c,c++,fortran \
 --exceptions=sjlj  \
 --use-lto \
 --no-multilib \
 --threads=posix \
 --buildroot=/c/projects/citrusperl/trunk/mingw/builds \
 --bootstrap
