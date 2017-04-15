#########################################################################################
# Package       Citrus::VendorPack::Build
# Description:  Modules Needed To Build Citrus Perl
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Build.pm 150 2012-10-12 03:42:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Build;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );

sub new {
    my $class = shift;
    
    my @modulelist = qw(
        ExtUtils::CBuilder
        ExtUtils::ParseXS
        threads
        threads::shared
        Thread::Queue
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Base Building Package',
          description => 'Updates to Core modules required when building the base Citrus Perl',
          installpath => 'privlib',
          can_remove  => 0,
        }
    );
    return $self;
}

1;
