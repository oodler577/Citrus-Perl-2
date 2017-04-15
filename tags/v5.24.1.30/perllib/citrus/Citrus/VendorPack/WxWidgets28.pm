#########################################################################################
# Package       Citrus::VendorPack::WxWidgets28
# Description:  Updates to Wx 2.8.x Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: WxWidgets28.pm 81 2012-10-05 14:44:06Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::WxWidgets28;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my $currentwidgets = ( Citrus::Flavour() eq 'el3' ) ? '2.8.10' : '2.8.12';
    
    my @modulelist = qw(
        Alien::wxWidgets
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "wxWidgets $currentwidgets Stable Package",
          description => "wxWidgets libraries for the $currentwidgets stable release of wxWidgets",
          conflicts   => [ qw( Wx30 WxWidgets30 WxExtra30 ) ],
          wxwidgets   => $currentwidgets,
        }
    );
    return $self;
}

sub can_build {
    my $self = shift;
    return 0 if Citrus::Architecture() =~ /(i64)/;
    return 1;
}

1;
