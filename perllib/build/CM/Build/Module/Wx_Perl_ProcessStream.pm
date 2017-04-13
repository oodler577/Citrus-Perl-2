#########################################################################################
# Package       CM::Build::Module::Wx::Perl::ProcessStream
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::Wx_Perl_ProcessStream;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-Perl-ProcessStream-0.32';
    $params{builder} = 'eumm';
    # $params{patches} = [ '' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_make_test {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make test);
    system( $command );
    return 1;
}

1;
