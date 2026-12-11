#########################################################################################
# Package       Citrus::Utils::MainWindow
# Description:  Citrus Utilities Main App Window
# Created       Fri Mar 30 14:15:46 2012
# SVN Id        $Id: MainWindow.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::MainWindow;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :misc :id  );
use Citrus::Utils::ArtProvider qw( :citrusart );
use CP::Language;
use CP;

use CP::Wx::Frame;
use base qw( CP::Wx::Frame );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    
    #-----------------------------------------------------------
    # Menu Commands
    #-----------------------------------------------------------
    
    my @accelerators;
    
    require Citrus::Utils::Menu::File;
    require Citrus::Utils::Menu::Tools unless Citrus->can('IsPortableRuntime');
    require Citrus::Utils::Menu::Help;
    my $fmenubar = Wx::MenuBar->new();
    {
        my $mhandler = Citrus::Utils::Menu::File->new(undef);
        my $mmenu = $mhandler->CreateMenu;
        $fmenubar->Append($mmenu, t('&File'));
        push( @accelerators, $mhandler->GetAccelerators );
    }
    
    unless (Citrus->can('IsPortableRuntime')) {
        my $mhandler = Citrus::Utils::Menu::Tools->new(undef);
        my $mmenu = $mhandler->CreateMenu;
        $fmenubar->Append($mmenu, t('&Tools'));
        push( @accelerators, $mhandler->GetAccelerators );
    }
    
    {
        my $mhandler = Citrus::Utils::Menu::Help->new(undef);
        my $mmenu = $mhandler->CreateMenu;
        my $helpname = ( Wx::wxMAC() ) ? '&Help' : t('&Help');
        $fmenubar->Append($mmenu, $helpname);
        push( @accelerators, $mhandler->GetAccelerators );
    }
    
    $self->SetMenuBar($fmenubar);
    $self->SetAcceleratorTable( Wx::AcceleratorTable->new( @accelerators ) );
    
    #---------------------------------------------------------
    # Controls
    #---------------------------------------------------------
    
    my $mainpanelclass = Citrus->can('IsPortableRuntime')
        ? 'Citrus::Utils::Panel::Portable' : 'Citrus::Utils::Panel::Standard';
    
    $mainpanelclass->require;
    my $mainpanel = $mainpanelclass->new($self);
    CP::LogDebug('Using main panel class "%s" in %s', $mainpanelclass, __PACKAGE__);
    
    #---------------------------------------------------------
    # Layout
    #---------------------------------------------------------
    
    my $mainsizer = Wx::BoxSizer->new( wxVERTICAL );
    
    $mainsizer->Add($mainpanel, 1, wxEXPAND|wxALL, 0);
    
    $self->SetSizerAndFit($mainsizer);
    {
        my $cs = $self->GetSize;
        $self->SetMinSize($cs);
    }
    
    # redo load layout accounting for minsize
    $self->LoadFrameLayout if $self->GetSaveLayout;
    
    #---------------------------------------------------------
    # Appearance
    #---------------------------------------------------------
    
    $self->SetIcon( Wx::ArtProvider::GetIcon(CITRUS_ART_ID_FRAME_ICON, CITRUS_ART_CLIENT_APP, Wx::Size->new(16,16)) );
    return $self;
}

# Override base method and return true / false
sub QueryEventClose {
    my $self = shift;
    return $self->WaitForQuestion(t('Are you sure you wish to close the %s application?', CP::TheApp->GetAppName));
}

1;
