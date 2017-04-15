#########################################################################################
# Package       CM::Build::Module::Data_UUID
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::ExtUtils_FakeConfig;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'ExtUtils-FakeConfig-0.12';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'extutils_fakeconfig.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
