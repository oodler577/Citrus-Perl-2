#########################################################################################
# Package       CP::LogTarget::Console
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: Console.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::Console;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );

use CP::Constant qw( :log );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new('Console');
    return $self;
}

sub PrintLog {
    my ($self, $level, $message) = @_;
    #my $timestamp = scalar localtime(time);
    if ( $level == CP_LOG_LEVEL_ERROR || $level == CP_LOG_LEVEL_WARN  ) {
        print STDERR $self->GetLogTimeStamp . ': ' . $self->get_string_for_level($level) . ' ' . $message . "\n";
        STDERR->flush;
    } else {
        print STDOUT $self->GetLogTimeStamp . ': ' . $self->get_string_for_level($level) . ' ' . $message . "\n";
        STDOUT->flush;
    }
}


1;
