#########################################################################################
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::Net_XMPP;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Net-XMPP-1.05';
    $params{builder} = 'mb';
    #$params{patches} = [ 'some patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_build_test {
    my $self = shift;
    # my linux VMS cough on opening port 5022
    return 1;
}

sub get_prereq {
    my $self = shift;
    return qw( Authen::SASL Digest::SHA1 XML::Stream LWP::Online YAML::Tiny );
}

1;
