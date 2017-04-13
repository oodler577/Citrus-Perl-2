#########################################################################################
# Package       CP::LogTarget::Base
# Description:  Package Description
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::Base;

#########################################################################################

use CP::Perl;

require CP::Class;
use base qw( CP::Class );
use CP::Constant qw( :log );

our @properties = qw (Serial Type LocalLevel);

__PACKAGE__->create_both_accessors( @properties );

sub new {
    my ($class, $type) = @_;
    my $self = $class->SUPER::new();
    $self->SetType($type);
    $self->SetLocalLevel(undef);
    return $self;
}

sub get_string_for_level {
    my($self, $level) = @_;
    my $strvalue = '';
        
    if( $level == CP_LOG_LEVEL_ERROR ) {
        $strvalue = 'Error   :';
    } elsif( $level == CP_LOG_LEVEL_WARN ) {
        $strvalue = 'Warning :';
    } elsif( $level == CP_LOG_LEVEL_MESSAGE ) {
        $strvalue = 'Message :';
    } elsif( $level == CP_LOG_LEVEL_NOTICE ) {
        $strvalue = 'Notice  :';
    } elsif( $level == CP_LOG_LEVEL_INFO ) {
        $strvalue = 'Info    :';
    } elsif( $level == CP_LOG_LEVEL_DEBUG ) {
        $strvalue = 'Debug   :';
    } else {
        $strvalue = '        :';
    }
    return $strvalue;
}

sub get_level_for_string {
    my($self, $strval) = @_;
    my $level = CP_LOG_LEVEL_INFO;
    $strval =~ s/^[:\s]+//;
    $strval =~ s/[:\s]+$//;
            
    if( $strval eq 'Error' ) {
        $level = CP_LOG_LEVEL_ERROR;
    } elsif($strval =~ /^Warn/ ) {
        $level = CP_LOG_LEVEL_WARN;
    } elsif($strval eq 'Message' ) {
        $level = CP_LOG_LEVEL_MESSAGE;
    } elsif($strval eq 'Notice' ) {
        $level = CP_LOG_LEVEL_NOTICE;
    } elsif($strval eq 'Info' ) {
        $level = CP_LOG_LEVEL_INFO;
    } elsif($strval eq 'Debug' ) {
        $level = CP_LOG_LEVEL_DEBUG;
    } else {
        $level = CP_LOG_LEVEL_INFO;
    }
    
    return $level;
}

sub parse_log_params {
    my $self = shift;
    my @args = @_;
    if( (scalar @args) == 1 ) { unshift(@args, '%s'); }
    return ( @args );
}

sub GetEffectiveLogLevel {
    return (defined($_[0]->GetLocalLevel)) ? $_[0]->GetLocalLevel : CP::GetEffectiveLogLevel();
}

sub Log {
    my($self, $level, @params) = @_;
    return if $level > $self->GetEffectiveLogLevel;
    @params = $self->parse_log_params(@params);
    my $format = shift(@params);
    no warnings;
    my $msg = ( @params ) ? sprintf($format, @params) : $format;
    $self->PrintLog($level, $msg);
}

sub LogDouble { shift->Log(@_); }

sub PrintLog {
    my ($self, $level, $message) = @_;
    warn qq(Method PrintLog not overridden in logging class ) . ref($self);
}

sub LogStatus {
    # noop by default
}

sub LogFlush {
    # noop by default
}

sub GetLogTimeStamp {
    my $self = shift;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);
    $year += 1900;
    $mon = sprintf("%02d", $mon+1);
    $mday = sprintf("%02d", $mday);
    $hour = sprintf("%02d", $hour);
    $min = sprintf("%02d", $min);
    $sec = sprintf("%02d", $sec);
    return qq($year-$mon-$mday $hour:$min:$sec);
}


1;
