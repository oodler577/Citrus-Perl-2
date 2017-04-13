#########################################################################################
# Package       CM::Build::Config;
# Description:  Build Configuration Reader
# Created       Mon Aug 01 14:13:17 2011
# SVN Id        $Id: Config.pm 193 2013-05-19 04:18:51Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Config;

#########################################################################################

use strict;
use warnings;
require Exporter;
use base qw( Exporter );
require Config;
use CM;
use feature qw( switch );

our $FLAVOUR;
our $WIDGETS;
our $PERLVERSION;
our $DISTNAME;
our $RELEASE;
our $MINGWVERS;
our $ARCH;
our $SIGNATURE;
our $MACOSXMIN;
our $MACSDK;
our $UPDATE;
our $DISTLONGNAME;

our $defaults = {
    wxwidgets28  => '2.8.12',
    wxwidgets30  => '3.0.2',
    perlversion  => '5.24.1',
    flavour      => 'standard',
    release      => 20,
    mingwversion => 'SEH',
};

my $_darwinversion;
my $_mac_data = {
    flavour   => 'standard',
    macosxmin => '10.7',
    sdk       => '/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.7.sdk',
};

if( CM::IsMac() && qx(uname -r) =~ /^(\d+)\./ ) {
    $_darwinversion = $1;
    
    # Darwin versions to MacOSX & archs & SDKs               minver supported ?
    # 8     Tiger           10.4   10.4u    ppc i386                     10.3
    # 9     Leopard         10.5   10.5     ppc i386                     10.3
    # 10    Snow Leopard    10.6   10.6     ppc i386 x86_64              10.4
    # 11    Lion            10.7   10.7     x86_64                       10.6
    # 12    Mountain Lion   10.8   10.8     x86_64                       10.7              
    # 13    Mavericks       10.9   10.9     x86_64                       10.7
    # 14    Yosemite        10.10  10.10    x86_64                       10.7
    # 15    El Capitan      10.11  10.11    x86_64                       10.7
    # 16    Sierra          10.12  10.12    x86_64                       10.7
    
    if( $_darwinversion < 10 ) {
        $_mac_data->{macosmin} = '10.4';
        $_mac_data->{flavour} = 'universal';
    } elsif( $_darwinversion == 10 )  {
        $_mac_data->{macosmin} = '10.6';
        $_mac_data->{flavour} = 'standard';
        my $sdk1 = qq(/Developer/SDKs/MacOSX10.6.sdk);
        my $sdk2 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.6.sdk);
        $_mac_data->{sdk} = ( -d $sdk2 ) ? $sdk2 : $sdk1;
    } elsif( $_darwinversion == 11 )  {
        $_mac_data->{macosmin} = '10.7';
        $_mac_data->{flavour} = 'standard';
        my $sdk1 = qq(/Developer/SDKs/MacOSX10.7.sdk);
        my $sdk2 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.7.sdk);
        $_mac_data->{sdk} = ( -d $sdk2 ) ? $sdk2 : $sdk1;
    } else  {
        my $sdkminor = $_darwinversion - 4;
        $_mac_data->{macosmin} = '10.7';
        $_mac_data->{flavour} = 'standard';
        $_mac_data->{sdk} = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.${sdkminor}.sdk);
    }
}

if($ENV{CITRUS_BUILDING_RAW}) {
    $FLAVOUR     = $ENV{CITRUS_BUILDING_RAW_FLAVOUR} || $defaults->{flavour};
    $FLAVOUR     = 'el3' if CM::IsEL3();
    $FLAVOUR     = $_mac_data->{flavour} if( CM::IsMac() );
    $WIDGETS     = $defaults->{wxwidgets30};
    $WIDGETS     = '2.8.10' if $FLAVOUR eq 'el3';
    $PERLVERSION = _set_perl_version() ;
    $DISTNAME    = $ENV{CITRUS_BUILDING_RAW_DISTNAME} || 'CitrusPerl';
    $DISTLONGNAME = $ENV{CITRUS_BUILDING_RAW_DISTLONGNAME} || 'Citrus Perl';
    $RELEASE     = $ENV{CITRUS_BUILDING_RAW_RELEASE} || $defaults->{release};
    $MINGWVERS   = $ENV{CITRUS_BUILDING_RAW_MINGWV} || $defaults->{mingwversion};
    $ARCH        = _determine_architecture();
    $SIGNATURE   = _create_signature();
    if( CM::IsMac() ) {
        $MACOSXMIN   = $_mac_data->{macosmin};
        $MACSDK      = $_mac_data->{sdk};
    } else {
        $MACOSXMIN = '';
        $MACSDK = '';
    }
} else {
    require Citrus;
    $FLAVOUR     = Citrus::Flavour();
    $WIDGETS     = $defaults->{wxwidgets30};
    $WIDGETS     = '2.8.10' if $FLAVOUR eq 'el3';
    $PERLVERSION = Citrus::PerlVersion();
    $DISTNAME    = Citrus::DistName();
    $DISTLONGNAME  = Citrus::DistLongName();
    $RELEASE     = $defaults->{release};
    $MINGWVERS   = Citrus::GCCRelease();
    $ARCH        = Citrus::Architecture();
    $SIGNATURE   = Citrus::Signature();
    if( CM::IsMac() ) {
        $MACOSXMIN   = Citrus::OSXMinVersion();
        $MACSDK      = Citrus::OSXSDK();
    } else {
        $MACOSXMIN = '';
        $MACSDK = '';
    }
}

print q(CM::Build::Configure :) . qq(\n);
print qq(\t Flavour      : $FLAVOUR\n);
print qq(\t Widgets      : $WIDGETS\n);
print qq(\t Perl         : $PERLVERSION\n);
print qq(\t Dist         : $DISTNAME\n);
print qq(\t Release      : $RELEASE\n);
print qq(\t MinGW        : $MINGWVERS\n);
print qq(\t Architecture : $ARCH\n);
print qq(\t Signature    : $SIGNATURE\n);

sub _set_perl_version {
    if( $ENV{CITRUS_MAKE_PERL_514} ) {
        $PERLVERSION = '5.14.2';
    } elsif( $ENV{CITRUS_MAKE_PERL_516} ) {
        $PERLVERSION = '5.16.3';
    } elsif( $ENV{CITRUS_MAKE_PERL_518} ) {
        $PERLVERSION = '5.18.0';
    } elsif( $ENV{CITRUS_MAKE_PERL_512} ) {
        $PERLVERSION = '5.12.4';
    } elsif( $ENV{CITRUS_MAKE_PERL_520} ) {
        $PERLVERSION = '5.20.0';
    } elsif( $ENV{CITRUS_MAKE_PERL_522} ) {
        $PERLVERSION = '5.22.0';
    } elsif( $ENV{CITRUS_MAKE_PERL_524} ) {
        $PERLVERSION = '5.24.1';
    } else {
        $PERLVERSION = $defaults->{perlversion};
    }
}

sub _get_release_number {
    my $perlmajor = ( split(/\./, $PERLVERSION) )[1];
    my $release = $perlmajor . sprintf("%02d", $RELEASE);
}

sub _determine_architecture {
    if( CM::IsMac()) {
        if( $_darwinversion >= 10 ) {
            return $ENV{CITRUS_MAKE_ARCH} || 'i64';
        } else {
            return 'u32';
        }
    }
    return $ENV{CITRUS_MAKE_ARCH} || 'x64';
}
    
sub _create_signature {
    my @perlparts = split(/\./, $PERLVERSION);
    my $signature = $FLAVOUR . '-' . $perlparts[0] . $perlparts[1] . sprintf("%02d", $perlparts[2]);
    my $os = ( CM::IsLinux() )
        ? 'linux'
        : ( CM::IsWindows() )
            ? 'msw'
            : 'osx';
    
    my $release = sprintf("%03d", $RELEASE);
    $signature .= qq(-${os}-${ARCH}-${release});
    return $signature;
}

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    return $self;
}

sub flavour { return $FLAVOUR; }

sub wxwidgets { return $WIDGETS; }

sub perlversion  { return $PERLVERSION; }

sub distname     { return $DISTNAME; }

sub distlongname  { return $DISTLONGNAME; }

sub releasenumber { return $RELEASE; }

sub mingwversion { return $MINGWVERS; }

sub architecture { return $ARCH; }

sub signature    { return $SIGNATURE; }

sub macsdk    { return $MACSDK; }

sub macminversion    { return $MACOSXMIN; }

1;
