#########################################################################################
# Package       CM::Build::Module::Data_UUID
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::DBI;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'DBI-1.636';
    $params{builder} = 'eumm';
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
