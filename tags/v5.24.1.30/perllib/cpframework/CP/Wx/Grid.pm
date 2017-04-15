#########################################################################################
# Package       CP::Wx::Grid
# Description:  Grid Classes
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Grid.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Grid;

#########################################################################################

use CP::Perl;
use Wx::Grid;
use Wx qw( :window );
use CP::Wx::Window;
use CP::Constant qw( :constructor );

use base qw( Wx::Grid CP::Wx::Window );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD;

our $_cp_default_style = &Wx::wxWANTS_CHARS;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );
    return $self;
}


1;
