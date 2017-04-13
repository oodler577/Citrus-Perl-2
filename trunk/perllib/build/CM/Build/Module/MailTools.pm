#########################################################################################
# Package       CM::Build::Module::MailTools
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
# 
#########################################################################################

package CM::Build::Module::MailTools;


#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    
    
    $params{sourcename} = 'MailTools-2.18';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'some.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
