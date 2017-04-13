#########################################################################################
# Package       CM::Build::Module::Win32_ODBC
# Description:  Win32_ODBC
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: Win32_ODBC.pm 2 2012-07-11 12:43:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Win32_ODBC;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

use Config;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Win32-ODBC-0.035';
    $params{builder} = 'eumm';
    $params{patches} = [];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;    
    my $command = qq(perl Makefile.PL PREFIX=$prefix);
    $command .= qq( CCFLAGS=\"$Config{ccflags} -fpermissive");    
    system( $command ) and die qq(Failed to Makefile);
}

1;
