#########################################################################################
# Package       CP::Wx::SplitterWindow
# Description:  Wx::SplitterWindow
# Created       Tue Apr 02 17:02:45 2013
# SVN Id        $Id: SplitterWindow.pm 10 2013-04-02 22:23:24Z Mark Dootson $
# Copyright:    Copyright (c) 2013 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::SplitterWindow;

#########################################################################################

use CP::Perl;
use Wx;
use CP::Constant;
use CP;
use base ( &Wx::wxVERSION >= 2.009 )
    ? qw( Wx::SplitterWindow CP::Wx::Control )
    : qw( Wx::SplitterWindow CP::Wx::Window );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD;

our $_cp_default_style = &Wx::wxSP_NOBORDER;

sub new {
    my $class = shift;
    $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                              ->_cpwx_self_init(  @_ , $_cp_constructor_type );
}

1;
