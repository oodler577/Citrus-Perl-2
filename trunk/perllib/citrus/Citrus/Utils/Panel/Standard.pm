#########################################################################################
# Package       Citrus::Utils::Panel::Standard
# Description:  Standard Main Panel
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: Standard.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Panel::Standard;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :id :misc );
use CP::Language;

use CP::Wx::Controls;
use base qw( CP::Wx::Panel );

use Citrus::Utils::Constant qw( :events );
use Wx::Event qw( EVT_COMMAND );

__PACKAGE__->create_dual_accessors( qw( managepanel createpanel execpanel ) );

require Citrus::Utils::Panel::Manage;
require Citrus::Utils::Panel::CreateDist;
require Citrus::Utils::Panel::Executables;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    
    #----------------------------------
    # Controls
    #----------------------------------
    
    my $notebook = CP::Wx::Notebook->new($self);
    
    my $managepanel = Citrus::Utils::Panel::Manage->new($notebook);
    
    my $createpanel = Citrus::Utils::Panel::CreateDist->new($notebook);
    
    my $execpanel = Citrus::Utils::Panel::Executables->new($notebook);
    
    $notebook->AddPage($managepanel, t('Manage Installation'), 1, -1);
    $notebook->AddPage($createpanel, t('Create New Distribution'), 0, -1);
    $notebook->AddPage($execpanel,   t('Create Dependent Executable'), 0, -1);
    
    $self->managepanel( $managepanel );
    $self->createpanel( $createpanel );
    $self->execpanel( $execpanel );
    
    $self->enable_panels;
    
    #----------------------------------
    # Events
    #----------------------------------
    
    EVT_COMMAND($self, $managepanel, CITRUS_EVT_REFRESH_PANELS, sub { shift->OnEvtRefreshPanels( @_ ); } );
        
    #----------------------------------
    # Layout
    #----------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    $mainsizer->Add($notebook,1,wxEXPAND|wxALL,0);
    
    $self->SetSizerAndFit($mainsizer);
    
    #----------------------------------
    # Setup and Return
    #----------------------------------
    
    $managepanel->InitValidatedPanel;
    $createpanel->InitValidatedPanel;
    $execpanel->InitValidatedPanel;
    
    return $self;
}

sub OnEvtRefreshPanels {
    my ($self, $event ) = @_;
    $self->enable_panels;
}

sub enable_panels {
    my $self = shift;
    if( CP::TheApp->GetCitrusAppMode == CP::TheApp->CITRUS_MODE_INSTALL ) {
        $self->createpanel->Enable(0);
        $self->execpanel->Enable(0);
    } else {
        $self->createpanel->Enable(1);
        $self->execpanel->Enable(1);
    }
}

1;
