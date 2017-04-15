#########################################################################################
# Package       CM::Build::Module::Data_UUID
# Description:  XML::Parser Builder
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: Mac_SystemDirectory.pm 26 2012-08-23 17:10:07Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Mac_SystemDirectory;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Mac-SystemDirectory-0.06';
    $params{builder} = 'eumm';
    $params{patches} = [ 'Mac-SystemDirectory-0.06-m.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    my $command = qq(perl -MConfig_osx Makefile.PL PREFIX=$prefix);
    
    #for my $sdkversion( qw( 9 8 7 6 5 4u) ) {
    #
    #    my $sdk2 = qq(/Developer/SDKs/MacOSX10.${sdkversion}.sdk);
    #    my $sdk1 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.${sdkversion}.sdk);
    #    my $tempsdk = ( -d $sdk2 ) ? $sdk2 : $sdk1;
    #    if( -d $tempsdk ) {
    #        $ENV{FAKECONFIG_USE_SDK} = '10.' . $sdkversion;
    #        last;
    #    }
    #}
    
    
    $ENV{FAKECONFIG_USE_DEFAULT_GCC} = 1;
    my $result = system( $command );
    #delete $ENV{FAKECONFIG_USE_SDK};
    delete $ENV{FAKECONFIG_USE_DEFAULT_GCC};
    die qq(Failed to Makefile) if $result;
    
}

1;
