#!/usr/bin/perl
use strict;
use warnings;
use lib './perllib';

my($perlversion, $arch, $release) = @ARGV;

$release ||= '1';

unless($perlversion && $arch) {
    print q(./build_perl.pl <perlversion> <x86|x86_64> [ releasenum ]) . qq(\n);
    exit(1);
}

require Citrus::Build::Base;

my $builder = Citrus::Build::Base->new($perlversion, $arch, $release);

$builder->build_perl;

1;




