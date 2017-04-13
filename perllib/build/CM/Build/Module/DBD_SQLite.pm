#########################################################################################
# Package       CM::Build::Module::DBD_SQLite
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::DBD_SQLite;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'DBD-SQLite-1.54';
    $params{builder} = 'eumm';
    # $params{patches} = [ 'sqlite.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
