#########################################################################################
# Package       CP
# Description:  Main CP Module
# Created       Thu Dec 08 07:35:12 2011
# svn id        $Id: CP.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP;

#########################################################################################

# don't want experimental warnings for now
BEGIN {
    $SIG{__WARN__} = sub { warn("$_[0]") unless $_[0] =~ /is experimental/; };
}

# We must have an application config - so
# we need a dummy one for syntax checkers
BEGIN { if( !$CP::_ISCONFIGURED ) { require CP::Application; CP::Application->import(); }}

# package CP::Application::Config loads the main part of package CP
# we're just here for the Modern::Perl / Perl5i type import

use CP::Perl;
require Exporter;
use base qw( Exporter );

our $VERSION = '0.10';

our @EXPORT = qw( RF );

our $_CPLOADED = 1;

sub RF  { CP::GetResourceFile( @_ ) };

1;
