#########################################################################################
# Package       CP::LogTarget::SysLog;
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: SysLog.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::SysLog;;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );
use Sys::Syslog;
use CP::Constant qw( :log );

sub new {
    my ($class, $serviceidentity, $facility) = @_;
    $facility ||= 'daemon';
    my $self = $class->SUPER::new('SysLog');

    eval { Sys::Syslog::closelog; };

    Sys::Syslog::openlog($serviceidentity,'pid',$facility);

    return $self;
}

sub PrintLog {
    my ($self, $level, $message) = @_;

    my $loglevel = undef;
    
    if( $level == CP_LOG_LEVEL_ERROR ) {
        $loglevel = 'err';
    } elsif( $level == CP_LOG_LEVEL_WARN ) {
        $loglevel = 'warn';
    } elsif( $level == CP_LOG_LEVEL_MESSAGE ) {
        $loglevel = 'notice';
    } elsif( $level == CP_LOG_LEVEL_NOTICE ) {
        $loglevel = 'notice';
    } elsif( $level == CP_LOG_LEVEL_INFO ) {
        $loglevel = 'info';
    } elsif( $level == CP_LOG_LEVEL_DEBUG ) {
        $loglevel = 'debug';
    } else {
        # debug
        $loglevel = 'debug';
    }
        
    {
        my $errors = $@;
        local $@;
        eval {
            Sys::Syslog::syslog($loglevel, '%s', $message);
        };
        if($@ ne '') {
            # syslog error
            croak ($@);
        } else {
            $@ = $errors;
        }
    }
    
    return;
    
}

sub DESTROY {
    eval { Sys::Syslog::closelog; };
}

1;
