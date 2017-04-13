#########################################################################################
# Package       CP::Wx::MacCommonHelpMenu
# Description:  Menu Base Helper
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: MacCommonHelpMenu.pm 2 2012-10-03 00:56:34Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::MacCommonHelpMenu;

#########################################################################################

use strict;
use Wx qw( wxTheApp :bitmap :id);
use CP::Wx::Menu;
use base qw( CP::Wx::Menu );
use CP ;
use Carp;
use CP::Language;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub CreateMenu {
    my $self = shift;
    my $parent = $self->GetParent;
    my $menu = Wx::Menu->new();
    $self->AddMenuItem($menu, t("&Help Contents"), t('Help Contents'), \&OnMenuContents,  \&OnMenuUIContents );
    $self->AddMenuItem($menu, t("&About"), t('About'), \&OnMenuAbout,  \&OnMenuUIAbout, wxID_ABOUT );
    return $menu;
}

#-----------------------------------------
# COMMANDS
#-----------------------------------------

sub OnMenuContents {
    my ($parent, $event) = @_;
    wxTheApp->DisplayHelpContents;
}

sub OnMenuAbout {
    my ($parent, $event) = @_;
    wxTheApp->OnMenuAbout;
}

#-----------------------------------------
# UI UPDATES
#-----------------------------------------

sub OnMenuUIContents {
    my ($parent, $event) = @_;
    
}

sub OnMenuUIAbout {
    my ($parent, $event) = @_;
    
}

1;
