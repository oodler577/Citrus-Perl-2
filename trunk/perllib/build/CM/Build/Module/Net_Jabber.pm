#########################################################################################
# Package       CM::Build::Module::Net::Jabber
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::Net_Jabber;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Net-Jabber-2.0';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'threads.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_make_test {
    my $self = shift;
    # my linux VMS cough on opening port 5022 ?
    return 1;
}

#sub get_prereq {
#    my $self = shift;
#    return qw( Authen::SASL Digest::SHA1 XML::Stream LWP::Online YAML::Tiny );
#}

1;
