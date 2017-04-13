#########################################################################################
# Package       CP::Application
# Description:  Application Base
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application;

#########################################################################################

use CP::Perl;
use CP::Application::Config;
use CP::Constant qw( :application :log );
our $conf;
require Win32 if $^O eq 'MSWin32';
umask 0000;

#------------------------------------------------------------
# Imports
#------------------------------------------------------------

sub import {
    my( $class, %importconfig ) = @_;
    CP::Application::Config->make_config( %importconfig );
}

sub Run { CP::RunApp() }


1;
