#########################################################################################
# Package       CP::Wx::Event
# Description:  Custom Events
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Event.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Event;

#########################################################################################

use CP::Perl;
use Wx;

require Exporter;
use base qw( Exporter );

our(@EXPORT_OK, %EXPORT_TAGS);
our $CP_ID_ANY = -1;

%EXPORT_TAGS = ( all => \@EXPORT_OK, everything => \@EXPORT_OK);

#----------------------------------------------------------------------------------------
# Internal ID definitions
#----------------------------------------------------------------------------------------

my $_CP_ID_VIRTUAL_SELECTION_CHANGED = Wx::NewEventType();
my $_CP_ID_VIRTUAL_KEYBOARD = Wx::NewEventType();
my $_CP_ID_VIRTUAL_MOUSE = Wx::NewEventType();
my $_CP_ID_PROCESS_UIUPDATE = Wx::NewEventType();
my $_CP_ID_PATH_CHANGED = Wx::NewEventType();

#----------------------------------------------------------------------------------------
# External ID definitions
#----------------------------------------------------------------------------------------

sub cpEVT_ID_VIRTUAL_SELECTION_CHANGED () { $_CP_ID_VIRTUAL_SELECTION_CHANGED }
sub cpEVT_ID_VIRTUAL_KEYBOARD () { $_CP_ID_VIRTUAL_KEYBOARD }
sub cpEVT_ID_VIRTUAL_MOUSE () { $_CP_ID_VIRTUAL_MOUSE }
sub cpEVT_ID_PROCESS_UIUPDATE () { $_CP_ID_PROCESS_UIUPDATE }
sub cpEVT_ID_PATH_CHANGED () { $_CP_ID_PATH_CHANGED }

#----------------------------------------------------------------------------------------
# Event Macro Definitions
#----------------------------------------------------------------------------------------

# sub EVT_EXMP_EVT          ($$)    { $_[0]->Connect( $CP_ID_ANY, $CP_ID_ANY, &EVENT_TYPE, $_[1] ) }
# sub EVT_EXMP_CMD_EVT      ($$$)   { $_[0]->Connect( $_[1],    $CP_ID_ANY, &EVENT_TYPE, $_[2] ) }
# sub EVT_EXMP_CMD_EVT_RANGE($$$$)  { $_[0]->Connect( $_[1],    $_[2],    &EVENT_TYPE, $_[3] ) }
# sub EVT_EXMP_CMD_ANYTHING ($$$$$) { $_[0]->Connect( $_[1],    $_[2],    $_[3],       $_[4] ) }

sub EVT_CP_VIRTUAL_SELECTION_CHANGED($$$) { $_[0]->Connect( $_[1], $CP_ID_ANY, &CP::Wx::Event::cpEVT_ID_VIRTUAL_SELECTION_CHANGED, $_[2] ) }
sub EVT_CP_VIRTUAL_KEYBOARD         ($$$) { $_[0]->Connect( $_[1], $CP_ID_ANY, &CP::Wx::Event::cpEVT_ID_VIRTUAL_KEYBOARD, $_[2] ) }
sub EVT_CP_VIRTUAL_MOUSE            ($$$) { $_[0]->Connect( $_[1], $CP_ID_ANY, &CP::Wx::Event::cpEVT_ID_VIRTUAL_MOUSE, $_[2] ) }
sub EVT_CP_PROCESS_UIUPDATE         ($$$) { $_[0]->Connect( $_[1], $CP_ID_ANY, &CP::Wx::Event::cpEVT_ID_PROCESS_UIUPDATE, $_[2] ) }
sub EVT_CP_PATH_CHANGED             ($$$) { $_[0]->Connect( $_[1], $CP_ID_ANY, &CP::Wx::Event::cpEVT_ID_PATH_CHANGED, $_[2] ) }

#----------------------------------------------------------------------------------------
# Export Tags
#----------------------------------------------------------------------------------------

our @VIRTUALLISTCONST = qw(

EVT_CP_VIRTUAL_SELECTION_CHANGED
cpEVT_ID_VIRTUAL_SELECTION_CHANGED
EVT_CP_VIRTUAL_KEYBOARD
cpEVT_ID_VIRTUAL_KEYBOARD
EVT_CP_VIRTUAL_MOUSE
cpEVT_ID_VIRTUAL_MOUSE

);

# add exports
push ( @EXPORT_OK, @VIRTUALLISTCONST );

$EXPORT_TAGS{listvirtual} = \@VIRTUALLISTCONST;

#--------------------------------------------------------

our @UIUPDATECONST = qw(

EVT_CP_PROCESS_UIUPDATE
cpEVT_ID_PROCESS_UIUPDATE

);

# add exports
push ( @EXPORT_OK, @UIUPDATECONST );

$EXPORT_TAGS{uiupdate} = \@UIUPDATECONST;

#--------------------------------------------------------

our @PATHCONST = qw(

EVT_CP_PATH_CHANGED
cpEVT_ID_PATH_CHANGED

);

# add exports
push ( @EXPORT_OK, @PATHCONST );

$EXPORT_TAGS{path} = \@PATHCONST;


#########################################################################################

package CP::Wx::EvtHandler;

#########################################################################################
use strict;
use Wx;
use base qw ( Wx::EvtHandler );

sub new {
    my ($class, $window) = @_;
    my $handler = $class->SUPER::new;
    $window->PushEventHandler( $handler );
    $handler->{_cp_event_handler_connect_target} = Wx::wxMSW || Wx::wxVERSION >= 2.009
        ? $window
        : $window;  # only seems to work this way - ought to be $window->GetEvtHandler
    return $handler;
}

sub Target { $_[0]->{_cp_event_handler_connect_target}; }


#----------------------------------------------------------------------------------------
# Base Package For both types of custom events
#----------------------------------------------------------------------------------------

########################################

package CP::Wx::EventBase;

########################################

use base qw( Exporter );
use Wx qw(:id wxEVENT_PROPAGATE_NONE wxEVENT_PROPAGATE_MAX );
use feature qw( switch );

sub ResumePropagation {
    my ($self, $level) = @_;
    $self->_cp_event_store_propagation_level($level);
    $self->SUPER::ResumePropagation($level);
}

sub _cp_event_store_propagation_level {
    my ($self, $level) = @_;
    $self->{_cp_plbase_event_propagation} = $level;
}

sub GetPropagationLevel {
    my $self = shift;
    return $self->{_cp_plbase_event_propagation};
}

sub StopPropagation {
    my $self = shift;
    $self->_cp_event_store_propagation_level(wxEVENT_PROPAGATE_NONE);
    return $self->SUPER::StopPropagation;
}

#######################################

package CP::Wx::Event;

#######################################

use Wx qw( wxEVENT_PROPAGATE_NONE wxEVENT_PROPAGATE_MAX );
use base qw( Wx::PlEvent CP::Wx::EventBase );
use Carp;

sub new {
    my $class = shift;

    my $eventtype = (exists $_[0]) ? $_[0] : 0;
    my $sourceid  = (exists $_[1]) ? $_[1] : 0;

    # restore sanity by having same param order as CommandEvent constructor
    my $self = $class->SUPER::new( $sourceid, $eventtype );
    $self->_cp_event_store_propagation_level(wxEVENT_PROPAGATE_NONE);
    return  $self;
}

sub IsCommandEvent { 0 }

sub Clone {
    my $self = shift;
    my $class = ref($self);
    my $sourceid = $self->GetId;
    my $eventtype = $self->GetEventType;

    my $clone = $class->new($eventtype, $sourceid);

    # defined
    my $val = $self->GetEventObject;
    if(defined($val)) { $clone->SetEventObject($val); }

    $val = $self->GetTimestamp;
    if(defined($val)) { $clone->SetTimestamp($val); }

    # defaults
    $clone->Skip($self->GetSkipped);

    # propagation
    my $iscommand = $self->IsCommandEvent;
    my $proplevel = $self->GetPropagationLevel;
    given ( $proplevel ) {
        when ( wxEVENT_PROPAGATE_NONE ) {
            $clone->StopPropagation if($iscommand);
        }
        when ( wxEVENT_PROPAGATE_MAX ) {
            $clone->ResumePropagation($proplevel) if(!$iscommand);
        }
        default {
            # user has set prop level
            $clone->ResumePropagation($proplevel);
        }
    }
    return $clone;
}

#----------------------------------------------------------------------------------------
# CP::Wx::CommandEvent - Use as base for custom Command Events
#----------------------------------------------------------------------------------------

###########################################

package CP::Wx::CommandEvent;

###########################################

use Wx qw( wxEVENT_PROPAGATE_MAX wxEVENT_PROPAGATE_NONE);
use base qw( Wx::PlCommandEvent CP::Wx::EventBase );

sub new {
    my $class = shift;
    my $eventtype = (exists $_[0]) ? $_[0] : 0;
    my $sourceid  = (exists $_[1]) ? $_[1] : 0;
    my $self = $class->SUPER::new( $eventtype, $sourceid  );
    $self->_cp_event_store_propagation_level(wxEVENT_PROPAGATE_MAX);
    return  $self;
}

sub IsCommandEvent { 1 }

sub IsSelection  { 0 }
sub IsChecked    { 0 }
sub GetSelection { undef }

sub Clone {
    my $self = shift;
    my $class = ref($self);
    my $sourceid = $self->GetId;
    my $eventtype = $self->GetEventType;

    my $clone = $class->new($eventtype, $sourceid);

    # defined
    my $val = $self->GetEventObject;
    if(defined($val)) { $clone->SetEventObject($val); }

    $val = $self->GetTimestamp;
    if(defined($val)) { $clone->SetTimestamp($val); }

    # defaults
    $clone->Skip($self->GetSkipped);
    
    # propagation
    my $iscommand = $self->IsCommandEvent;
    my $proplevel = $self->GetPropagationLevel;
    given ( $proplevel ) {
        when ( wxEVENT_PROPAGATE_NONE ) {
            $clone->StopPropagation if($iscommand);
        }
        when ( wxEVENT_PROPAGATE_MAX ) {
            $clone->ResumePropagation($proplevel) if(!$iscommand);
        }
        default {
            # user has set prop level
            $clone->ResumePropagation($proplevel);
        }
    }

    $clone->SetClientData( $self->GetClientData );
    $clone->SetExtraLong( $self->GetExtraLong );
    $clone->SetInt( $self->GetInt );
    $clone->SetString( $self->GetString );
    
    return $clone;
}

#########################################################################################

package CP::Wx::Event::VirtualSelection;

#########################################################################################

use strict;
use warnings;
use base qw( CP::Wx::CommandEvent );
use Wx;

sub new {
    my ($class, @args) = @_;
    unshift(@args, &CP::Wx::Event::cpEVT_ID_VIRTUAL_SELECTION_CHANGED ) if((scalar @args) == 1);
    my $self = $class->SUPER::new(@args);
    return $self;
}

sub GetSelectedItems {
    my $self = shift;
    my $win = $self->_get_list_control;
    my $selections = $win->GetSelectedItems;
    return $selections;
}

sub GetSelectedKeys {
    my $self = shift;
    my $win = $self->_get_list_control;
    my $selections = $win->GetSelectedKeys;
    return $selections;
}

sub GetSelectedItemCount {
    my $self = shift;
    my $win = $self->_get_list_control;
    $win->GetSelectedItemCount;
}

sub _get_list_control { Wx::Window::FindWindowById($_[0]->GetId, undef); }

sub Clone {
    my $self = shift;
    my $clone = $self->SUPER::Clone(@_);
    return $clone;
}

1;
