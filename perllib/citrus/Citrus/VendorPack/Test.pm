#########################################################################################
# Package       Citrus::VendorPack::Test
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Test;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;

sub new {
    my $class = shift;
    
    my $module = $ENV{CITRUS_VENDORPACK_MODULETEST};
    die 'ENV CITRUS_VENDORPACK_MODULETEST is not set' unless $module;
    my @modulelist = ( $module );
    
    my $self = $class->SUPER::new(
        { modulelist   => \@modulelist,
          packname     => 'Testing Package',
          description  => 'Test module build within package',
          can_remove   => 0,
          running_test => 1,
        }
    );
    return $self;
}

1;
