#########################################################################################
# Package       CP::Wx::Dialog
# Description:  Dialog
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Dialog.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Dialog;

#########################################################################################
use CP::Perl;
use Wx qw( wxTheApp :id :window :misc :dialog :frame);
use Wx::Event qw( EVT_CLOSE EVT_UPDATE_UI EVT_BUTTON );
use CP::Constant qw( :constructor );
use CP;
use CP::Language;

use CP::Wx::TopLevelWindow;
use base qw( Wx::Dialog CP::Wx::TopLevelWindow );

our @properties = qw( ValidationData cp_dialog_cancelled cp_dialog_destroy_ok );

__PACKAGE__->create_both_accessors( @properties );

my $_cp_constructor_type = CP_CONSTRUCTOR_LABELLED;
my $_cp_default_style = &Wx::wxDEFAULT_DIALOG_STYLE|&Wx::wxFRAME_NO_TASKBAR;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );
    
    $self->SetTitle( CP::TheApp->GetAppName ) if !$self->GetTitle;
    
    # defaults for dialog
    $self->SetExtraStyle( $self->GetExtraStyle | wxWS_EX_VALIDATE_RECURSIVELY | wxWS_EX_PROCESS_UI_UPDATES );

    # standard dialog setup
    EVT_CLOSE($self, sub { $_[0]->OnEventClose( $_[1] ); } );
    EVT_UPDATE_UI($self, $self, sub { $_[0]->OnEventUpdateUI( $_[1] ); } );
    EVT_BUTTON($self, wxID_CANCEL, sub { $_[0]->OnCancelButtonPress( $_[1] ); } );
    $self->set_cp_dialog_destroy_ok( (CP::IsMac()) ? 0 : 1 );
    return $self;
}

sub Show {
    my ($self, $show) = @_;
    ## We are handling our own updates
    $show = 1 if !defined($show);
    if($show) {
        if(my $vdata = $self->GetValidationData) {
            $vdata->read_data;
        }
        $self->set_cp_dialog_cancelled(0);
        $self->UpdateWindowUI(wxUPDATE_UI_RECURSE);
    }
    $self->SUPER::Show($show);
}

sub Destroy {
    my $self = shift;
    if( $self->get_cp_dialog_destroy_ok ) {
        $self->set_cp_dialog_destroy_ok( 0 );
        return $self->SUPER::Destroy(@_);
    } else {
        return 1;
    }
}

sub ShowModal {
    my ($self ) = @_;
    ## We are handling our own updates
    if(my $vdata = $self->GetValidationData) {
        $vdata->read_data;
    }
    $self->set_cp_dialog_cancelled(0);
    $self->UpdateWindowUI(wxUPDATE_UI_RECURSE);
    my $rval = $self->SUPER::ShowModal();
    $self->set_cp_dialog_destroy_ok( 1 );
    if(my $vdata = $self->GetValidationData) {
        $vdata->flush_if_dirty if $rval == wxID_OK;
    }
    return $rval;
}

sub OnEventClose {
    my ($self, $event) = @_;
    if($self->QueryEventClose) {
        $event->Skip(1);
        $self->Destroy;
    } else {
        $event->Skip(0);
    }
}

sub OnEventUpdateUI {
    my ($self, $event) = @_;
    $event->Skip(1);
}

sub QueryEventClose {
    my $self = shift;
    return $self->CheckCanDialogClose;
}

sub CheckCanDialogClose {
    my $self = shift;
    my $rval = 1;
    return 1 if $self->get_cp_dialog_cancelled;
    if(my $vdata = $self->GetValidationData) {
        if($self->TransferDataFromWindow && $vdata->is_dirty) {
            $rval = $self->WaitForQuestion(t('You have unsaved changes in the dialog. Do you want to cancel without applying changes?'));
            $self->set_cp_dialog_cancelled(1) if($rval);
        }
    }
    return $rval;
}

sub OnCancelButtonPress {
    my($self, $event) = @_;
    if($self->CheckCanDialogClose) {
        $self->set_cp_dialog_destroy_ok( 1 );
        $self->EndModal(wxID_CANCEL);
    }
}

1;
