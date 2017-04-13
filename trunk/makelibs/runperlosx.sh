#!/bin/sh
export CITRUS_BUILDING_RAW=1
export CITRUS_BUILDING_RAW_FLAVOUR=standard
export CITRUS_MAKE_ARCH=i64
perl -I../perllib/build $@
