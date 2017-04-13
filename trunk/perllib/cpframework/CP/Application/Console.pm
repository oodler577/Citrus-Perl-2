#########################################################################################
# Package       CP::Application::Console
# Description:  Console specific 
# Created       Thu Dec 08 09:05:21 2011
# svn id        $Id: Console.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Console;

#########################################################################################

use CP::Perl;
require CP::Application::Base;
use base qw( CP::Application::Base );
use CP;

our $CONSOLEAPP;

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    $CONSOLEAPP = $self;
    return $self;
}

sub OnInit {
    my $self = shift;
    CP::LogDebug('Basic OnInit Called');
}


sub MainLoop {
    my $self = shift;
    CP::LogError('Override MainLoop in derived class');
}

sub OnExit {
    my $self = shift;
    CP::LogDebug('Basic OnExit Called');
}

1;
