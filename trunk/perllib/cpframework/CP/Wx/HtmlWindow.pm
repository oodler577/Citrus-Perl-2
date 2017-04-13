#########################################################################################
# Package       CP::Wx::HtmlWindow
# Description:  Wx::HtmlWindow
# Created       Tue Apr 02 17:02:45 2013
# SVN Id        $Id: HtmlWindow.pm 11 2013-04-02 22:36:51Z Mark Dootson $
# Copyright:    Copyright (c) 2013 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::HtmlWindow;

#########################################################################################

use CP::Perl;
use Wx::Html;
use CP::Constant;
use CP;
use base qw( Wx::HtmlWindow CP::Wx::Window );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD;

our $_cp_default_style = &Wx::wxHW_NO_SELECTION;

sub new {
    my $class = shift;
    $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                              ->_cpwx_self_init(  @_ , $_cp_constructor_type );
}

1;
