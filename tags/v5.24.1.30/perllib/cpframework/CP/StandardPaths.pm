#########################################################################################
# Package       CP::StandardPaths
# Description:  Standard Paths 
# Created       Wed Feb 24 02:25:23 2010
# svn id        $Id: StandardPaths.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2010 Mark Dootson
#########################################################################################

package CP::StandardPaths;

#########################################################################################

use strict;
require Exporter;
use base qw( Exporter );
use feature qw( switch );
use Carp;

use CP;

our $_config = {};

sub CPWIN_FOLDER_PERSONAL       ()       { 0x0005 }
sub CPWIN_FOLDER_LOCAL_APPDATA  ()       { 0x001C }    # this is used to get app data root
sub CPWIN_FOLDER_APPDATA        ()       { 0x001A }
sub CPWIN_FOLDER_COMMON_APPDATA ()       { 0x0023 }

&_app_init;

sub _app_init {
    #----------------------
    # OS Specific Init
    #----------------------
    given ( $^O ) {
        when( m/^mswin/i ) {
            _init_mswin();
        }
        when( m/^darwin/i ) {
            _init_osx();
        }
        when( m/^linux/i ) {
            _init_linux();
        }
        default {
            croak(t('Operating system %s is not supported', $^O));
        }
    }
    #----------------------
    # Common init
    #----------------------
    _init_common();
}

sub _init_common {
    my $vendorname = ( CP::IsLinux ) ? '.' . CP::GetConfigValue('vendorshortname') : CP::GetConfigValue('vendorshortname');
    my $prodname   = CP::GetConfigValue('productshortname');
    my $appname    = CP::GetConfigValue('appshortname');    
    my $path = $_config->{datadir};
    for my $main ( $vendorname, $prodname, $appname ) {
        $path .= '/' . $main;
        mkdir($path, 0700) if !-d $path;
        my $minor = $path . '/' . 'data';
        mkdir($minor, 0700) if !-d $minor;
        $minor = $path . '/' . 'conf';
        mkdir($minor, 0700) if !-d $minor;
    }
    $_config->{vendordata}    = qq($_config->{datadir}/$vendorname/data);
    $_config->{productdata}   = qq($_config->{datadir}/$vendorname/$prodname/data);
    $_config->{appdata}       = qq($_config->{datadir}/$vendorname/$prodname/$appname/data);
    $_config->{vendorconfig}  = qq($_config->{datadir}/$vendorname/conf);
    $_config->{productconfig} = qq($_config->{datadir}/$vendorname/$prodname/conf);
    $_config->{appconfig}     = qq($_config->{datadir}/$vendorname/$prodname/$appname/conf);
}

sub _init_mswin {
    $_config->{datadir} = CP::GetPerlPath(
            Win32::GetFolderPath(CPWIN_FOLDER_LOCAL_APPDATA, 1));
    $_config->{docdir} = CP::GetPerlPath(
            Win32::GetFolderPath(CPWIN_FOLDER_PERSONAL, 1));
}

sub _init_osx {
    $_config->{datadir} = $ENV{HOME} . '/Library/Application Support';
    $_config->{docdir} = $ENV{HOME} . '/Documents';
}

sub _init_linux {
    $_config->{datadir} = $ENV{HOME};
    $_config->{docdir} = ( -d qq($ENV{HOME}/Documents) ) ? qq($ENV{HOME}/Documents) : $ENV{HOME};
}

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    return $self;
}

sub GetVendorDataDirectory      { return $_config->{vendordata} }
sub GetProductDataDirectory     { return $_config->{productdata} }
sub GetAppDataDirectory         { return $_config->{appdata} }

sub GetVendorConfigDirectory    { return $_config->{vendorconfig} }
sub GetProductConfigDirectory   { return $_config->{productconfig} }
sub GetAppConfigDirectory       { return $_config->{appconfig} }

sub GetDocumentDirectory { return $_config->{docdir} }

1;
