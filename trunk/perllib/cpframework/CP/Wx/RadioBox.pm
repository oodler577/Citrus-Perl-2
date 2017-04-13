#########################################################################################
# Package       CP::Wx::RadioBox
# Description:  Wx::RadioBox
# Created       Tue Apr 02 17:02:45 2013
# SVN Id        $Id: RadioBox.pm 10 2013-04-02 22:23:24Z Mark Dootson $
# Copyright:    Copyright (c) 2013 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::RadioBox;

#########################################################################################

use CP::Perl;
use Wx;
use CP::Constant;
use CP;
use base qw( Wx::RadioBox CP::Wx::Control );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_LABELLED |
                            &CP::Constant::CP_CONSTRUCTOR_CHOICES  |
                            &CP::Constant::CP_CONSTRUCTOR_RADIOBOX |
                            &CP::Constant::CP_CONSTRUCTOR_VALIDATED ;

our $_cp_default_style = &Wx::wxRA_SPECIFY_COLS;

sub new {
    my $class = shift;
    $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                              ->_cpwx_self_init(  @_ , $_cp_constructor_type );
}

1;
