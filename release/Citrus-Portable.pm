package Citrus;
use strict;
use warnings;
use Citrus::Utils::Portable ();

sub IsPortableRuntime { 1 }
sub DistName { 'citrus' }
sub DistLongName { Citrus::Utils::Portable::runtime_name() }
sub Version { '2' }
sub PerlVersion { substr "$^V", 1 }
sub RootPath { Citrus::Utils::Portable::root() . '/perl' }
sub Relocated { 1 }
1;
