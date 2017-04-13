#########################################################################################
# Package       CM::Build::Module::Wx_TreeListCtrl
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Wx_PdfDocument;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-PdfDocument-0.20';
    $params{builder} = 'mb';
    #$params{patches} = [ 'wx.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub extract_source {
    my $self = shift;
    $self->SUPER::extract_source( @_ );
    
    chdir( $self->buildpath );
    my $sourcename = 'wxpdfdoc-0.9.5.tar.gz';
    my $sourcetar = $self->trunkroot . qq(/libsource/$sourcename);
    File::Copy::copy($sourcetar, $sourcename) or die qq(failed to copy $sourcetar);
}

sub do_buildfile {
    my $self = shift;
    {
        my ( $osxSDKversion, $osxSDK );    
    
        if(CP::IsMac()) {
            if( $self->architecture ne 'u32' ) {
                ( $osxSDKversion, $osxSDK ) = $self->get_max_osk_min_sdk();
            } else {
                $osxSDKversion = '10.4u';
                $osxSDK = qq(/Developer/SDKs/MacOSX10.4u.sdk);
            }
            $ENV{FAKECONFIG_USE_SDK} = $osxSDKversion;
            $ENV{FAKECONFIG_USE_DEFAULT_GCC} = 1;
            $ENV{PERL5OPT} = '-MConfig_osx';
        }
        
        $self->SUPER::do_buildfile( @_ );
    }
}

sub do_build_install {
    my $self = shift;
    $self->SUPER::do_build_install( @_ );
    
    if( CP::IsMac()) {
        delete $ENV{PERL5OPT};
        delete $ENV{FAKECONFIG_USE_SDK};
        delete $ENV{FAKECONFIG_USE_DEFAULT_GCC};
    }
}

sub get_prereq {
    return ( qw(  Archive::Extract )  );
}


1;
