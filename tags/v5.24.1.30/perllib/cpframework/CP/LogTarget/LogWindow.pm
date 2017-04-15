#########################################################################################
# Package       CP::LogTarget::LogWindow
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: LogWindow.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::LogWindow;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );
use Scalar::Util qw ( weaken isweak );

sub new {
    my ($class, $logwindow) = @_;
    my $self = $class->SUPER::new('Console');
    $self->{_logwindow} = $logwindow;
    weaken( $self->{_logwindow} );
    return $self;
}

sub PrintLog {
    my ($self, $level, $message) = @_;
    if( isweak( $self->{_logwindow} )) {
        my $logmessage = $self->GetLogTimeStamp . ': ' . $self->get_string_for_level($level) . ' ' . $message;
        $self->{_logwindow}->Log($logmessage, $level);
    }
}


1;
