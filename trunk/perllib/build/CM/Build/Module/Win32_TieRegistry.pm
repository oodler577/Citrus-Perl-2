#########################################################################################
# Package       CM::Build::Module::Win32_TieRegistry
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Win32_TieRegistry;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Win32-TieRegistry-0.30';
    $params{builder} = 'eumm';
    # $params{patches} = [ 'win32-tieregistry.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
