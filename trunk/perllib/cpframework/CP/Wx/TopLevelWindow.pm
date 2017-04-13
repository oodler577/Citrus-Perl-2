#########################################################################################
# Package       CP::Wx::TopLevelWindow
# Description:  Window Mixin (ugly puggly) - stuff we only want for top level windows
# Created       Thu Mar 29 14:02:43 2012
# SVN Id        $Id: TopLevelWindow.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::TopLevelWindow;

#########################################################################################

use CP::Perl;
use CP::Wx::Window;
use base qw( CP::Wx::Window );

sub AllowCPWxLogGuiParent { 1 }

1;
