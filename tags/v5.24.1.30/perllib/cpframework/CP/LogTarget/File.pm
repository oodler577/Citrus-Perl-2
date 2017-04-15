#########################################################################################
# Package       CP::LogTarget::File
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: File.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::File;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );

use Fcntl qw( :flock );

sub new {
    my ($class, %params) = @_;
    my $self = $class->SUPER::new('File');
    if($params{filehandle}) {
        $self->{filehandle} = $params{filehandle};
    } else {
        my $result = open my $fh, '>>', $params{filename};
        croak(qq(Cannot open LogFile %s', $params{filename})) if !$result;
        $self->{filehandle} = $fh;
    }
    return $self;
}

sub PrintLog {
    my ($self, $level, $message) = @_;
    flock($self->{filehandle}, LOCK_EX );
    $self->{filehandle}->print($self->GetLogTimeStamp . ': ' . $self->get_string_for_level($level) . ' ' . $message . "\n");
    flock($self->{filehandle}, LOCK_UN );
}

sub DESTROY {
    my $self = shift;
    eval { $self->{filehandle}->close; }
}

1;
