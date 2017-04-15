#########################################################################################
# Package       Citrus::VendorPack::WxExtra30
# Description:  Updates to Wx 3.0.x Additional Modules
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::WxExtra30;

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
        Wx::PdfDocument
        Wx::Perl::TreeView
        Wx::Perl::ListView
        Wx::Perl::ListCtrl
        Wx::Perl::FSHandler::LWP
        Wx::Perl::ProcessStream
    );
    
    push( @modulelist, qw(Wx::GLCanvas));#  unless CP::IsLinux();
    
    # push ( @modulelist, 'Wx::ActiveX') if CP::IsWindows;
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Wx Extras for $currentwidgets Stable Package",
          description => "Wx additional modules package for the $currentwidgets stable release of wxWidgets",
          conflicts   => [ qw( Wx28 WxWidgets28 WxExtra28 ) ],
          requires    => [ qw( Wx30 WxWidgets30) ],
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
