#########################################################################################
# Package       Citrus::Utils::Menu::File
# Description:  File Menu
# Created       Fri Mar 30 14:15:46 2012
# SVN Id        $Id: File.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Menu::File;

#########################################################################################

use CP::Perl;
use Wx qw( wxTheApp :id :bitmap );
use CP::Wx::Menu;
use base qw( CP::Wx::Menu );
use CP;
use CP::Language;
use Citrus;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub CreateMenu {
    my $self = shift;
    my $parent = $self->GetParent;
    my $menu = Wx::Menu->new('');
    
    $self->AddMenuItem($menu, t("&Preferences"), t('Preferences'), \&OnMenuPreferences,  \&OnMenuUIPreferences, wxID_PREFERENCES );
    $menu->AppendSeparator;
    $self->AddMenuItem($menu, t('E&xit'), t('Exit'), \&OnMenuExit,  \&OnMenuUIExit, wxID_EXIT );
    
    return $menu;
}

#-----------------------------------------
# COMMANDS
#-----------------------------------------


sub OnMenuPreferences {
    my ($parent, $event) = @_;
    CP::TheApp->OnMenuPreferences;
}

sub OnMenuUIPreferences {
    my ($parent, $event) = @_;
    
}

sub OnMenuExit {
    my ($parent, $event) = @_;
    CP::TheApp->OnMenuExit;
}

sub OnMenuUIExit {
    my ($parent, $event) = @_;
    
}


1;
