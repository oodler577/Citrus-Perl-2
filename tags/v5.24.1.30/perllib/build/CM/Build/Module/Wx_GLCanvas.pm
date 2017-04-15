#########################################################################################
# Package       CM::Build::Module::Wx_GLCanvas
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Wx_GLCanvas;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-GLCanvas-0.09';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'wx.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    {
        local $ENV;
        $ENV{PERL5OPT} = '-MConfig_osx' if CP::IsMac();
        $self->SUPER::do_makefile( @_ );
    }
}

1;
