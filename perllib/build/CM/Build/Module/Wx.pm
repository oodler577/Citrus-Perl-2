#########################################################################################
# Package       CM::Build::Module::Wx
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Wx;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );


sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Wx-0.9929';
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
        my $command = qq(svn export https://wxperl.svn.sourceforge.net/svnroot/wxperl/wxPerl/trunk $sourcedir);
        system($command) and die 'Failed to checkout Wx from SVN';
    } else {
		$self->SUPER::extract_source( @_ );
	}
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
        
    #my $command = (CP::IsMac()) ? qq(perl -MConfig_osx Makefile.PL PREFIX=$prefix) : qq(perl Makefile.PL PREFIX=$prefix) ;
    my $command = (CP::IsMac()) ? qq(perl Makefile.PL PREFIX=$prefix) : qq(perl Makefile.PL PREFIX=$prefix) ;
    
    my ( $osxSDKversion, $osxSDK );    
    
    if(CP::IsMac()) {
		if( $self->architecture ne 'u32' ) {
            ( $osxSDKversion, $osxSDK ) = $self->get_max_osk_min_sdk();
		} else {
            $osxSDKversion = '10.4u';
			$osxSDK = qq(/Developer/SDKs/MacOSX10.4u.sdk);
		}
   
        #$ENV{FAKECONFIG_USE_SDK} = $osxSDKversion;
        #$ENV{FAKECONFIG_USE_DEFAULT_GCC} = 1;
        my $result = system( $command );
        #delete $ENV{FAKECONFIG_USE_SDK};
        #delete $ENV{FAKECONFIG_USE_DEFAULT_GCC};
        die qq(Failed to Makefile) if $result;
    } else {
        system( $command ) and die qq(Failed to Makefile);
    }
}

sub do_make_test {
    my $self = shift;
    # my linux VirtualBox VMs can't pass threads test - gtk+ on virtual box
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make test);
    if( CP::IsLinux() ) {
         system( $command );
    } else {
        system( $command ) and die qq(Failed to make test);
    }
    return 1;
}

sub do_make_install {
    my $self = shift;
    $self->SUPER::do_make_install( @_ );
    
    if(CP::IsMac()){
        # get rid of legacy wxPerl stuff
        my $targetdirectory = join('/', ($self->installprefix, 'lib/auto/Wx/wxPerl.app' ));
        CP::PurgeDirectory($targetdirectory);
		my $toplevelbinary = join('/', ($self->perlroot, 'bin/wxPerl' ));
        my $wxperlbinary = join('/', ($self->installprefix, 'bin/wxPerl' ));
        my $perlbinary = join('/',   ($self->perlroot, 'bin/perl' ));
        unlink($wxperlbinary);
		unlink($toplevelbinary);
        File::Copy::copy($perlbinary, $wxperlbinary) or die qq(Failed to copy perl binary: $!);
        chmod(0777, $wxperlbinary);
        
        chmod((stat "$perlbinary")[2] , $wxperlbinary);
        
        # get rid of vendor and site wxPerls
        
        for my $wxperlpath ( qw( vendor/bin/wxPerl site/bin/wxPerl bin/wxPerl) ) {
            my $wxfilepath = join('/', ($self->perlroot, $wxperlpath ));
            if( -f $wxfilepath ) {
                chmod(0777, $wxfilepath);
                unlink( $wxfilepath );
            }
        }
        
        print qq(replaced legacy wxPerl executables\n);
    }
}

1;
