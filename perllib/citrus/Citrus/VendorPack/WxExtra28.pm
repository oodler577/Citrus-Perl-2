#########################################################################################
# Package       Citrus::VendorPack::WxExtra28
# Description:  Updates to Wx 2.8.x Additional Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: WxExtra28.pm 115 2012-10-07 05:40:26Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::WxExtra28;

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
        Wx::Scintilla
        Wx::TreeListCtrl
    );
    
    push ( @modulelist, 'Wx::GLCanvas' ) unless ( Citrus::Flavour() eq 'el3' );
    push ( @modulelist, 'Wx::ActiveX') if CP::IsWindows;
    
    push( @modulelist, qw(
        Wx::PdfDocument
        Wx::Perl::TreeView
        Wx::Perl::ListView
        Wx::Perl::ListCtrl
        Wx::Perl::FSHandler::LWP
        Wx::Perl::ProcessStream )
        );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Wx Extras for $currentwidgets Stable Package",
          description => "Wx additional modules package for the $currentwidgets stable release of wxWidgets",
          conflicts   => [ qw( Wx29 WxWidgets29 WxExtra29 ) ],
          requires    => [ qw( Wx28 WxWidgets28 ) ],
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
