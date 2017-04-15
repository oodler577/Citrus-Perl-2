#########################################################################################
# Package       CM::Build::Module::Win32_API
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Win32_API;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Win32-API-0.84';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'win32-api.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
