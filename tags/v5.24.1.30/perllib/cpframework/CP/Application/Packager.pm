#########################################################################################
# Package       CP::Application::Packager
# Description:  Packaging
# Created       Thu Dec 08 10:20:45 2011
# svn id        $Id: Packager.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Packager;

#########################################################################################

use CP::Perl;

#------------------------------------------------------------------
# Check for CP Packager
#------------------------------------------------------------------

# the packager modules return locations for resources
# and files that may differ when packaged and not.
#
# No real modules have yet been written. :-(

if( $Citrus::Packager::PACKAGED ) {
    require CP::Application::Packager::Citrus;
} elsif( $Cava::Packager::PACKAGED ) {
    require CP::Application::Packager::Cava;
} elsif( $PerlApp::VERSION ) {
    require CP::Application::Packager::PerlApp;
} else {
    # default handling
    require CP::Application::Packager::None;
}

$CP::_ISPACKAGED = CP::Application::Packager::is_packaged();

1;
