#########################################################################################
# Package       CM::Build::Module::IPC_Run
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::IPC_Run;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use CP;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'IPC-Run-0.94_02';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'some patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_make_test {
    my $self = shift;
    # Borks on Windows  - timeout tests kill shell
    if( CP::IsWindows() ) {
        return 1
    }
    $self->SUPER::do_make_test();
}


1;
