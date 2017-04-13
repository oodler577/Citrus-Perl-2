#########################################################################################
# Package       Citrus::VendorPack::Tk
# Description:  Updates to Tk Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Tk.pm 159 2012-10-12 09:48:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Tk;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Tk
        Text::English
        Tk::Pod
        Tk::CursorControl
        Tk::ObjScanner
        Tk::ObjEditor
        Tk::NumEntry
        Tk::FireButton
        Tk::NumEntryPlain
        Tk::Date
        Tk::DateEntry
        Tk::PathEntry
        Tk::ToolBar
        Tk::HistEntry
        Tk::MListbox
        Tk::DirSelect
        Tk::ExecuteCommand
        Tk::FontDialog
        Tk::JBrowseEntry
        Tk::More
        Tk::Pod::Text
        Tk::XMLViewer
        Tk::SMListbox
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Tk Package',
          description => "Collection of modules for Perl Tk GUI toolkit.",
        }
    );
    return $self;
}

1;
