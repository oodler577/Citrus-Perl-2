#########################################################################################
# Package       CM::Build::Module::Win32API_Registry
# Description:  XML::Parser Builder
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: Win32API_Registry.pm 2 2012-07-11 12:43:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Win32API_Registry;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Win32API-Registry-0.33';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'win32api-registry.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
