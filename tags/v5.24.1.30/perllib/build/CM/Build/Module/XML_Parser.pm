#########################################################################################
# Package       CM::Build::Module::XML-Parser
# Description:  XML::Parser Builder
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::XML_Parser;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'XML-Parser-2.44';
    $params{builder} = 'eumm';
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    # expat location
    my($expatlib, $expatinc);
    #if(CP::IsWindows) {
    #    $expatlib = join( '/', ( $self->mingwroot, 'lib') );
    #    $expatinc = join( '/', ( $self->mingwroot, 'include') );
    #} else {
        $expatlib = join( '/', ( $self->trunkroot, 'libs',
                                 $self->citrusos,
                                 $self->architecture,
                                 'lib') );
        $expatinc = join( '/', ( $self->trunkroot, 'libs',
                                 $self->citrusos,
                                 $self->architecture,
                                 'include') );
    #}
    
    my $command = qq(perl Makefile.PL EXPATLIBPATH=$expatlib EXPATINCPATH=$expatinc PREFIX=$prefix);
    
    system( $command ) and die qq(Failed to Makefile);
}

1;
