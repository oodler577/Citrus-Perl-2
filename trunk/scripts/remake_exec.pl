#########################################################################################
# Description:  Remake the Exec Package ( just source and licenses)
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

use strict;
use warnings;
use Citrus;

my $iswindows = ( $^O =~ /^mswin/i );

my $runperl =  ( $iswindows ) ? 'runperl' : './runperl.sh';

my @generic = ( 'Exec' );

for my $package ( @generic ) {
    system(qq($runperl makepackage.pl $package)) and die qq(Failed to make package $package);
    system(qq($runperl installpackage.pl $package)) and die qq(Failed to install package $package);
}

system(qq($runperl makesrclic.pl)) and die qq(Failed to make exec source and licences);
system(qq($runperl createrepository.pl)) and die qq(Failed to create repository);

1;
