#!/usr/bin/perl

# For windows builds - run under MSYS2
# elsewhere use native Perl.
# Run from within scripts directory.

use strict;
use warnings;
use lib '../perllib/build';

my $arch = $ARGV[0] || 'none';

unless($arch =~ /^u32|i32|i64|x86|x64$/) {
    print qq(You did not provide a valid archicture\n);
    print qq(Valid architectures are:\n\n);
    print qq(x86  x64  i64\n);
    exit(1);
}

$ENV{CITRUS_BUILDING_RAW} = 1;
$ENV{CITRUS_BUILDING_RAW_FLAVOUR} = 'standard';
$ENV{CITRUS_MAKE_ARCH} = $arch;
$ENV{CITRUS_BUILDING_RAW_MINGWV} = ( $arch eq 'x86' ) ? 'DWARF' : 'SEH';

require CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

#$build->create_citrus_config;

$build->prepare_perl(1);

1;
