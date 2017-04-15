#########################################################################################
# Package       CP::Wx::Handler
# Description:  Simple base for handling tasks from the GUI
# Created       Sun Apr 01 00:00:06 2012
# SVN Id        $Id: Handler.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Handler;

#########################################################################################

use CP::Perl;
use CP::Class;
use base qw( CP::Class );

our @accessors = qw( parent );

__PACKAGE__->create_both_accessors( @accessors );

sub new {
    my ($class, $args) = @_;
    my $instanceargs = {};
    if ($args && ref($args) eq 'HASH') {
        %$instanceargs = %$args;
    } else {
        $instanceargs->{parent} = $args;
    }
    $instanceargs->{parent} ||= CP::TheApp->GetValidTopWindow;
    my $self = $class->SUPER::new( $instanceargs );
    return $self;
}

1;
