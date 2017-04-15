#########################################################################################
# Package       Citrus::VendorPack::Wx30
# Description:  Updates to Wx 3.0.x Modules
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Wx30;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my $currentwidgets = '3.0.2';
    
    my @modulelist = qw(
        Wx
        Wx::Demo
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Wx Main $currentwidgets Development Package",
          description => "Wx main package for the $currentwidgets development release of wxWidgets",
          conflicts   => [ qw( Wx28 WxWidgets28 WxExtra28 ) ],
          requires    => [ qw( WxWidgets30 ) ],
          wxwidgets   => $currentwidgets,
        }
    );
    return $self;
}

sub can_build {
    my $self = shift;
    return 0 if Citrus::Flavour() =~ /(el3|universal)/;
    return 1;
}

1;
