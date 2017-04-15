#########################################################################################
# Package       CP::LogTarget::EventLog;
# Description:  Package Description
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::EventLog;;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );
use Win32::EventLog;
use CP::Constant qw ( :log );

sub EVTID_INFO    () { 0x00000001 }
sub EVTID_MESSAGE () { 0x40000002 }
sub EVTID_WARNING () { 0x80000003 }
sub EVTID_ERROR   () { 0xC0000004 }

sub new {
    my ($class, $servicename, $machine) = @_;
    # servicename - the display name of the service
    $machine ||= '';
    my $self = $class->SUPER::new('EventLog');
    $self->{servicename} = $servicename;
    $self->{machine} = $machine;
    $self->{eventlogger} = undef;
    return $self;
}

sub logger {
    my $self = shift;
    if(!$self->{eventlogger}) {
        $self->{eventlogger} = Win32::EventLog->new( $self->{servicename}, $self->{machine} );
    }
    return $self->{eventlogger};
}

sub PrintLog {
    my ($self, $level, $message) = @_;
    my ($eventtype, $eventid);
    
    if( $level == CP_LOG_LEVEL_ERROR ) {
        $eventtype = Win32::EventLog::EVENTLOG_ERROR_TYPE();
        $eventid   = EVTID_ERROR;
    } elsif( $level == CP_LOG_LEVEL_WARN ) {
        $eventtype = Win32::EventLog::EVENTLOG_WARNING_TYPE();
        $eventid   = EVTID_WARNING;
    } elsif( $level == CP_LOG_LEVEL_MESSAGE || $level == CP_LOG_LEVEL_NOTICE || $level == CP_LOG_LEVEL_INFO ) {
        $eventtype = Win32::EventLog::EVENTLOG_INFORMATION_TYPE();
        $eventid   = EVTID_INFO;
    } else {
        # do nothing
        # debug output will be handled by standard console logger
    }

    return if !$eventid;

    $self->logger->Report({
       Source   =>  $self->{servicename},
       EventType => $eventtype,
       Category  => 0,
       EventID   => $eventid,
       Strings   => $message,
       Data      => "",
    });
    
    return;
}

1;
