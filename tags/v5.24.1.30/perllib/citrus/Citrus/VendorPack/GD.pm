#########################################################################################
# Package       Citrus::VendorPack::GD
# Description:  Updates to Tk Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: GD.pm 150 2012-10-12 03:42:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::GD;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my @modulelist = qw(
        SVG
        GD
        GD::Text
        GD::Graph
        GD::SVG
    );
    
    my $self = $class->SUPER::new(
        {
          modulelist  => \@modulelist,
          packname    => 'GD Package',
          description => "Collection of modules for GD graphics toolkit.",
        }
    );
    return $self;
}

1;
