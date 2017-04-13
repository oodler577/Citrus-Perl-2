#########################################################################################
# Package       CP::Application::Threaded
# Description:  Load threads module
# Created       Thu Dec 08 09:05:21 2011
# svn id        $Id: Threaded.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Threaded;

#########################################################################################

use CP::Perl;
use threads;
use threads::shared;
use Thread::Queue;

# Start a thread handling implementation here

1;
