#########################################################################################
# Package       CM::Build::Module::threads
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::XML_Stream;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'XML-Stream-1.24';
    $params{builder} = 'mb';
    #$params{patches} = [ 'some.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
