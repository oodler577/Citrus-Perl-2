#########################################################################################
# Package       CP::Wx::ProgressTask
# Description:  Custom Prog Dialog Task
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ProgressTask.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ProgressTask;

#########################################################################################
use CP::Perl;
use Wx qw( wxTheApp :id :window :misc :dialog :frame :gauge :sizer);
use Wx::Event qw( EVT_CLOSE EVT_UPDATE_UI EVT_BUTTON EVT_COMMAND );
use CP::Constant qw( :constructor );
use CP::Language;
use CP::Wx::Controls;
use CP::Wx::Window;
use base qw( Wx::Dialog CP::Wx::Window );
use Wx::Perl::ProcessStream qw( :everything );

__PACKAGE__->create_dual_accessors( qw( cpwx_dialog_cancelled
        cpwx_dialog_can_be_destroyed continueprogress lastmessage infotext
        progresstext progressgauge cancelbutton tasklist currenttask  ) );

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
    $self->infotext( CP::Wx::StaticText->new($self) );
    $self->progresstext( CP::Wx::StaticText->new($self) );
    $self->progressgauge( CP::Wx::Gauge->new($self, range => 1, size => [500,-1] ) );
    $self->cancelbutton( CP::Wx::Button->new($self, label => t('Cancel') ) );
    
    #-----------------------------------------------------------
    # Events
    #-----------------------------------------------------------
    
    EVT_WXP_PROCESS_STREAM_STDOUT( $self, sub { shift->evt_process_stdout( @_ ); } );
    EVT_WXP_PROCESS_STREAM_STDERR( $self, sub { shift->evt_process_stderr( @_ ); } );
    EVT_WXP_PROCESS_STREAM_EXIT( $self,   sub { shift->evt_process_exit( @_ ); } );
    EVT_CLOSE($self, sub { $_[0]->OnEventClose( $_[1] ); } );
    EVT_BUTTON($self, $self->cancelbutton, sub { $_[0]->OnCancelButtonPress( $_[1] ); } );
    $self->cpwx_dialog_can_be_destroyed( (CP::IsMac()) ? 0 : 1 );
    
    #------------------------------------------------------------------------------
    # Layout
    #------------------------------------------------------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    $mainsizer->Add($self->infotext, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($self->progresstext, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($self->progressgauge, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($self->cancelbutton, 0, wxALIGN_RIGHT|wxALL, 10);
    $self->SetSizerAndFit($mainsizer);
    $self->CenterOnParent;
    $self->continueprogress(1);
    $self->tasklist([]);
    return $self;
}

sub Pulse {
    my($self, $message) = @_;
    $self->progressgauge->Pulse;
    return $self->continueprogress if $self->lastmessage && $message && $self->lastmessage eq $message;
    $self->lastmessage($message);
    $self->SetProgressText($message);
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

sub AddTask {
    my($self, $task) = @_;
    push @{ $self->tasklist }, $task;
}

sub ShowModal {
    my ($self ) = @_;
    $self->cpwx_dialog_cancelled(0);
    my $rval = $self->SUPER::ShowModal();
    $self->cpwx_dialog_can_be_destroyed(1);
    return $rval;
}

sub EndModal {
    my( $self, $exitval ) = @_;
    $self->SUPER::EndModal( $exitval );
}

sub OnEventClose {
    my ($self, $event) = @_;
    $event->Skip(1);
    $self->Destroy;
}

sub OnCancelButtonPress {
    my($self, $event) = @_;
    $self->continueprogress(0);
    $self->cancelbutton->Enable(0);
    CP::LogWarning(t('User pressed cancel button'));
}

sub RunTasks {
    my $self = shift;
    Wx::Log::Suspend;
    my $timer = Wx::Timer->new( $self );
    Wx::Event::EVT_TIMER( $self, $timer, sub { $self->next_task } );
    $timer->Start( 100, 1 );
    my $result = wxID_CANCEL;
    try {
        $result = $self->ShowModal;
    } catch {
        CP::LogError($_);
    };
    Wx::Log::Resume;
    return $result;
}

sub RunExternalCommand {
    my($self, $params) = @_;
    my $proc = Wx::Perl::ProcessStream::Process->new($params, 'CP::Wx::ProgressTask', $self);
    $proc->SetMaxLines(50);
    $proc->SetAppCloseAction( wxpSIGKILL );
    my $pid = $proc->Run;
    if($pid) {
       $pid = $proc->GetPid;
    }
    return $pid;
}

sub SetProgressText {
    my($self, $text) = @_;
    $self->progresstext->SetLabel($text);
}

sub SetInfoText {
    my($self, $text) = @_;
    $self->infotext->SetLabel($text);
}

sub next_task {
    my($self, $message) = @_;
    CP::LogMessage( $message ) if $message;
    if( my $task = shift @{ $self->tasklist } ) {
        $self->currenttask($task);
        $task->set_progressdialog( $self );
        $self->currenttask->run_task;
    } else {
        $self->currenttask(undef);
        $self->tasklist([]);
        $self->EndModal(wxID_OK);
    }
}

sub task_error {
    my($self, $message) = @_;
    CP::LogError( $message ) if $message;
    CP::LogError(t('The task did not complete successfully.'));
    $self->currenttask(undef);
    $self->tasklist([]);
    $self->EndModal(wxID_CANCEL);
}

#-----------------------------------------------------------------
# Process Stream Events
#-----------------------------------------------------------------

sub evt_process_stdout {
    my($self, $event) = @_;
    if(my $process = $event->GetProcess ) {
        my $line = $event->GetLine;
        CP::LogDebug('Standard Out : %s', $line);
        if(my $task = $self->currenttask ) {
            my $continue = $task->on_evt_stdout($line);
            if(!$continue) {
                my $pid = $process->GetPid;
                kill "KILL", $pid;
            }
        }
    }
}

sub evt_process_stderr {
    my($self, $event) = @_;
    if(my $process = $event->GetProcess ) {
        my $line = $event->GetLine;
        CP::LogDebug('Standard Error : %s', $line);
        if(my $task = $self->currenttask ) {
            my $continue = $task->on_evt_stderror($line);
            if(!$continue) {
                my $pid = $process->GetPid;
                kill "KILL", $pid;
            }
        }
    }
}

sub evt_process_exit {
    my($self, $event) = @_;
    if(my $process = $event->GetProcess) {
        my $exitcode = $process->GetExitCode;
        CP::LogDebug('Process Exit : %s', $exitcode);
        $process->Destroy;
        if(my $task = $self->currenttask ) {
            $task->on_evt_exit($exitcode);
        }
    }
}

#########################################################################################

package CP::Wx::ProgressTask::Task;

#########################################################################################

use CP::Perl;
use base qw( CP::Class );
use Scalar::Util qw( isweak weaken );
use CP::Language;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub set_progressdialog {
    my($self, $dlg) = @_;
    $self->{progressdialog} = $dlg;
    weaken $self->{progressdialog};
}

sub get_progressdialog {
    my $self = shift;
    if( isweak $self->{progressdialog} ) {
        return $self->{progressdialog};
    } else {
        croak(t('Failed to maintain weak reference to progress dialog'));
    }
}

sub run_task {
    my ($self, $progdialog) = @_;

}

sub on_evt_stdout {
    my ($self, $msgline) = @_;
    $self->get_progressdialog->Pulse($msgline);
}

sub on_evt_stderror {
    my ($self, $errorline) = @_;
    $self->get_progressdialog->Pulse($errorline);
}

sub on_evt_exit {
    my ($self, $exitcode) = @_;
    if( $exitcode ) {
        $self->end_error( $exitcode );
    } else {
        $self->end_success( $exitcode );
    }
}

sub send_message {
    my($self, $message) = @_;
}

sub end_success {
    my($self, $exitcode) = @_;
    
}

sub end_error {
    my($self, $exitcode) = @_;
    
}

#########################################################################################

package CP::Wx::ProgressTask::Task::Archive;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;

__PACKAGE__->create_dual_accessors( qw( command archive commandpath restorepath
                                        errorpurgefiles errorpurgedirectories
                                        successpurgefiles successpurgedirectories
                                        mode
                                        ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $restorepath = getcwd();
    $self->restorepath( $restorepath );
    chdir $self->commandpath;
    my $dlg = $self->get_progressdialog;
    my $infotext = ( $self->mode eq 'extract' ) ? t('Extracting Archive') : t('Preparing Archive');
    $dlg->SetInfoText( $infotext );
    if( ( $self->mode eq 'archive' ) && -e $self->archive  ) {
        chmod( 0666, $self->archive );
        unlink $self->archive;
    }
    CP::LogDebug('Running Command : %s', $self->command);
    my $pid = $dlg->RunExternalCommand( $self->command );
}

sub end_error {
    my($self, $exitcode) = @_;
    {
        my $dlg = $self->get_progressdialog;
        if( my $purge = $self->errorpurgefiles ) {
            for my $file ( @$purge ) {
                if (-e $file ) {
                    $dlg->Pulse(t('Removing file %s', $file));
                    chmod( 0666, $file);
                    unlink($file);
                }
            }
        }
        if( my $purge = $self->errorpurgedirectories ) {
            for my $dir ( @$purge ) {
                if (-d $dir ) {
                   $dlg->Pulse(t('Removing directory %s', $dir));
                   CP::PurgeDirectory($dir);
                }
            }
        }
    }
    $self->cleanup;
    my $infotext = ( $self->mode eq 'extract' )
        ? t('Failed Extracting Archive %s',  $self->archive)
        : t('Failed Creating Archive %s',  $self->archive);
    $self->get_progressdialog->task_error( $infotext );
}

sub end_success {
    my($self, $exitcode) = @_;
    {
        my $dlg = $self->get_progressdialog;
        if( my $purge = $self->successpurgefiles ) {
            for my $file ( @$purge ) {
                if (-e $file ) {
                    $dlg->Pulse(t('Removing file %s', $file));
                    chmod( 0666, $file);
                    unlink($file);
                }
            }
        }
        if( my $purge = $self->successpurgedirectories ) {
            for my $dir ( @$purge ) {
                if (-d $dir ) {
                   $dlg->Pulse(t('Removing directory %s', $dir));
                   CP::PurgeDirectory($dir);
                }
            }
        }
    }    
    $self->cleanup;
    $self->get_progressdialog->next_task();
}

sub cleanup {
    my $self = shift;
    chdir $self->restorepath;
}

1;
