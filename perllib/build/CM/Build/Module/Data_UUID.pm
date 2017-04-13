#########################################################################################
# Package       CM::Build::Module::Data_UUID
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Data_UUID;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Data-UUID-1.221';
    $params{builder} = 'eumm';
    $params{patches} = [ 'Data-UUID-1.221.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
