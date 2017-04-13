#########################################################################################
# Description:  Make Module Installation
# Created       Tue Jul 26 01:37:21 2011
# svn id        $Id: makepackage.pl 81 2012-10-05 14:44:06Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################
BEGIN {
    use lib ( $^O =~ /^mswin/i ) ? 'C:/usr/local/citrusbuild/trunk/perllib/build' : '/usr/local/citrusbuild/trunk/perllib/build';
    use lib ( $^O =~ /^mswin/i ) ? 'C:/usr/local/citrusbuild/trunk/perllib/citrus' : '/usr/local/citrusbuild/trunk/perllib/citrus';
}

use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

my $module = $ARGV[0];

$ENV{CITRUS_VENDORPACK_MODULETEST} = $module;

$build->create_package('Test');

1;
