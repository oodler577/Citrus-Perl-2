#########################################################################################
# Package       CP::Wx::Frame
# Description:  Frame
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Frame.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Frame;

#########################################################################################
use CP::Perl;
use Wx qw( wxTheApp :id :window :misc :frame :statusbar :bitmap);
use Wx::Event qw( EVT_CLOSE EVT_MENU EVT_UPDATE_UI );
use CP::Constant qw( :constructor );
use CP;
use CP::Wx::Controls;

require CP::Wx::TopLevelWindow;
use base qw( Wx::Frame CP::Wx::TopLevelWindow );

our @properties = qw( ValidationData SaveLayout );

__PACKAGE__->create_both_accessors( @properties );
__PACKAGE__->create_ro_accessors( qw( nostatusbar ) );

my $_cp_constructor_type = CP_CONSTRUCTOR_LABELLED;
my $_cp_default_style = &Wx::wxDEFAULT_FRAME_STYLE;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(
               $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                     ->_cpwx_self_init(  @_ , $_cp_constructor_type );

    $self->SetTitle( CP::TheApp->GetAppName ) if !$self->GetTitle();
    $self->SetExtraStyle( $self->GetExtraStyle | wxWS_EX_PROCESS_UI_UPDATES | wxWS_EX_VALIDATE_RECURSIVELY );
    unless( $self->nostatusbar ) {
        $self->SetStatusBar( Wx::StatusBar->new($self, wxID_ANY, wxST_SIZEGRIP) );
        EVT_UPDATE_UI($self, $self->GetStatusBar, sub { $_[0]->OnEventUpdateStatusBarUI( $_[1] ); } );
    }
    EVT_CLOSE($self, sub { $_[0]->OnEventClose( $_[1] ); } );
    EVT_UPDATE_UI($self, $self, sub { $_[0]->OnEventUpdateFrameUI( $_[1] ); } );
    
    $self->LoadFrameLayout if $self->GetSaveLayout;
    return $self;
}

sub Show {
    my ($self, $show) = @_;
    $show = 1 if !defined($show);
    $self->UpdateWindowUI(wxUPDATE_UI_RECURSE) if($show);
    $self->SUPER::Show($show);
}

#------------------------------------------------------------
# Close Events
#------------------------------------------------------------

sub OnEventClose {
    my ($self, $event) = @_;
    my $canveto = $event->CanVeto;
    if( $self->QueryEventClose )  {
        $event->Skip(1);
        $self->SaveFrameLayout() if($self->GetSaveLayout());
        $self->Destroy;
    } else {
        if($canveto) {
            $event->Skip(0);
            $event->Veto(1);
        } else {
            $event->Skip(1);
            $self->SaveFrameLayout() if($self->GetSaveLayout());
            $self->Destroy;
        }
    }
}

sub QueryEventClose {
    my ($self, $event) = @_;   
    return 1;
}

#------------------------------------------------------------
# Common UI Update Events
#------------------------------------------------------------

sub OnEventUpdateFrameUI {
    my ($self, $event) = @_;
    $event->Skip(0);
}

sub OnEventUpdateStatusBarUI {
    my ($self, $event) = @_;
    $event->Skip(0);
}

#------------------------------------------------------------
# Layout Save / Load Methods
#------------------------------------------------------------

sub SaveFrameLayout {
    my $self = shift;
    my $winrect = $self->GetRect();
    my ($width, $height) = ( Wx::wxMAC ) ? $self->GetClientSizeWH : $self->GetSizeWH ;
    my $idkey = '/' . $self->GetName();
    CP::LogDebug('Saving Frame Layout For: %s', $self->GetName );
    my $config = wxTheApp->GetConfig;
    $config->Write($idkey . '/position/left',$winrect->x);
    $config->Write($idkey . '/position/top',$winrect->y);
    $config->Write($idkey . '/position/width',$width);
    $config->Write($idkey . '/position/height',$height);
    $config->Write($idkey . '/position/saved','1');
}

sub LoadFrameLayout {
    my $self = shift;
    my $minsize = $self->GetMinSize;
    my $config = wxTheApp->GetConfig;
    my $idkey = '/' . $self->GetName();
    CP::LogDebug('Loading Frame Layout For: %s', $self->GetName );
    my $left = $config->Read($idkey . '/position/left','0');
    my $top = $config->Read($idkey . '/position/top','0');
    my $width = $config->Read($idkey . '/position/width','800');
    my $height = $config->Read($idkey . '/position/height','600');
    my $saved = $config->Read($idkey . '/position/saved',0);
    
    $width = $minsize->GetWidth if ( $width < $minsize->GetWidth );
    $height = $minsize->GetHeight if ( $height < $minsize->GetHeight );

    $self->SetSize($left, $top, $width, $height);
    $self->SetClientSize([$width, $height]) if Wx::wxMAC();
    $self->Centre if(!$saved);
}


1;
