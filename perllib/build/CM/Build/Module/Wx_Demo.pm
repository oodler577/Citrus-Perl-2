#########################################################################################
# Package       CM::Build::Module::Wx_Demo
# Description:  XML::Parser Builder
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: Wx_Demo.pm 193 2013-05-19 04:18:51Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Wx_Demo;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-Demo-0.23';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'wx.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub extract_source {
    my $self = shift;
    if(0) {
        chdir( $self->buildroot );
        my $sourcedir = $self->sourcename;
        my $command = qq(svn export https://wxperl.svn.sourceforge.net/svnroot/wxperl/wxDemo/trunk $sourcedir);
        system($command) and die 'Failed to checkout Wx::Demo from SVN';
    } else {
        $self->SUPER::extract_source( @_ );
    }
}


1;
