#########################################################################################
# Package       CP::Wx::MacCommonFileMenu
# Description:  Menu Base Helper
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: MacCommonFileMenu.pm 2 2012-10-03 00:56:34Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::MacCommonFileMenu;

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
    my $menu = Wx::Menu->new('');
    $self->AddMenuItem($menu, t('P&references'), t('Preferences'), \&OnMenuPreferences,  \&OnMenuUIPreferences, wxID_PREFERENCES );
    $self->AddMenuItem($menu, t('E&xit'), t('Exit'), \&OnMenuExit,  \&OnMenuUIExit, wxID_EXIT );
    return $menu;
}

#-----------------------------------------
# COMMANDS
#-----------------------------------------

sub OnMenuPreferences {
    my ($parent, $event) = @_;
    wxTheApp->OnMenuPreferences;
}

sub OnMenuExit {
    my ($parent, $event) = @_;
    wxTheApp->OnMenuExit;
}

#-----------------------------------------
# UI UPDATES
#-----------------------------------------

sub OnMenuUIPreferences {
    my ($parent, $event) = @_;
    
}

sub OnMenuUIExit {
    my ($parent, $event) = @_;
    
}


1;
