#!/bin/sh
export CITRUS_BUILDING_RAW=1
export CITRUS_BUILDING_RAW_FLAVOUR=standard
export CITRUS_MAKE_ARCH=x64
export CITRUS_BUILDING_RAW_MINGWV=SEH
perl -I../perllib/build $@
