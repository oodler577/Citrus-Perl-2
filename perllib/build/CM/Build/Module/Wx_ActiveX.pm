#########################################################################################
# Package       CM::Build::Module::Wx_ActiveX
# Description:  XML::Parser Builder
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: Wx_ActiveX.pm 2 2012-07-11 12:43:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Wx_ActiveX;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-ActiveX-0.16';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'wx-activex.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
