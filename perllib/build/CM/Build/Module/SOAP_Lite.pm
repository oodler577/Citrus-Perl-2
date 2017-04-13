#########################################################################################
# Package       CM::Build::Module::SOAP_Lite
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::SOAP_Lite;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'SOAP-Lite-1.20';
    $params{builder} = 'eumm';
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $command = qq(perl Makefile.PL --noprompt PREFIX=$prefix);
    
    system( $command ) and die qq(Failed to Makefile);
}

sub get_prereq {
    return ( qw(  IO::SessionData XML::Parser::Lite )  );
}

1;
