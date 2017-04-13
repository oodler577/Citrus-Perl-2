#########################################################################################
# Package       CP::Wx::ProgressDialog
# Description:  Custom Prog Dialog
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ProgressDialog.pm 11 2013-04-02 22:36:51Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ProgressDialog;

#########################################################################################
use CP::Perl;
use Wx qw( wxTheApp :id :window :misc :dialog :frame :gauge :sizer);
use Wx::Event qw( EVT_CLOSE EVT_UPDATE_UI EVT_BUTTON );
use CP::Constant qw( :constructor );
use CP::Language;
use CP::Wx::Controls;
use base qw( Wx::Dialog CP::Wx::Window );

our @properties = qw( ProgressGauge ProgressText CancelButton );

__PACKAGE__->create_both_accessors( @properties );
__PACKAGE__->create_dual_accessors( qw( cpwx_dialog_cancelled
        cpwx_dialog_can_be_destroyed continueprogress lastmessage) );

my $_cp_constructor_type = CP_CONSTRUCTOR_LABELLED;
my $_cp_default_style    = &Wx::wxCAPTION;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );
                                         
    $self->SetTitle( CP::TheApp->GetAppName ) if !$self->GetTitle;
    
    #------------------------------------------------------------------------------
    # CONTROLS
    #------------------------------------------------------------------------------
    
    my $progtext = CP::Wx::StaticText->new($self);
    $self->SetProgressText($progtext);
    my $proggauge = CP::Wx::Gauge->new($self, range => 1, size => [400,-1] );
    $self->SetProgressGauge($proggauge);
    
    my $buttoncancel = CP::Wx::Button->new($self, label => t('Cancel') );
    $self->SetCancelButton($buttoncancel);
    
    # standard dialog setup
    EVT_CLOSE($self, sub { $_[0]->OnEventClose( $_[1] ); } );
    EVT_BUTTON($self, $buttoncancel, sub { $_[0]->OnCancelProgressButtonPress( $_[1] ); } );
    $self->cpwx_dialog_can_be_destroyed( (CP::IsMac()) ? 0 : 1 );
    
    #------------------------------------------------------------------------------
    # Layout
    #------------------------------------------------------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    $mainsizer->Add($progtext, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($proggauge, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($buttoncancel, 0, wxALIGN_RIGHT|wxALL, 10);
    $self->SetSizerAndFit($mainsizer);
    $self->CenterOnParent;
    $self->Show(1);
    $self->continueprogress(1);
    return $self;
}

sub Pulse {
    my($self, $message) = @_;
    my $tctrl = $self->GetProgressText;
    my $gctrl = $self->GetProgressGauge;
    $gctrl->Pulse;
    return $self->continueprogress if $self->lastmessage && $message && $self->lastmessage eq $message;
    $self->lastmessage($message);
    $tctrl->SetLabel($message);
    return $self->continueprogress;
}

sub Destroy {
    my $self = shift;
    if($self->cpwx_dialog_can_be_destroyed) {
        $self->cpwx_dialog_can_be_destroyed( 0 );
        return $self->SUPER::Destroy(@_);
    } else {
        return 1;
    }
}

sub ShowModal {
    my ($self ) = @_;
    $self->cpwx_dialog_cancelled(0);
    my $rval = $self->SUPER::ShowModal();
    $self->cpwx_dialog_can_be_destroyed(1);
    return $rval;
}

sub OnEventClose {
    my ($self, $event) = @_;
    $event->Skip(1);
    $self->Destroy;
}

sub OnCancelProgressButtonPress {
    my($self, $event) = @_;
    $self->continueprogress(0);
    $self->GetCancelButton->Enable(0);
}

1;
