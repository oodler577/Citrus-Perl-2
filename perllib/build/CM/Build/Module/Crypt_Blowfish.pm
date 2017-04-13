#########################################################################################
# Package       CM::Build::Module::Crypt-Blowfish
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Crypt_Blowfish;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use Config;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Crypt-Blowfish-2.14';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'crypt-blowfish.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
