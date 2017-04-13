#########################################################################################
# Package       CM
# Description:  Base CM Package
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM;

#########################################################################################

use strict;
use warnings;
require Exporter;
use base qw( Exporter );
use CP;
use CM::Constant qw( :terminal );
use feature qw( switch );
use CP::Language;
use Cwd;
use Storable;

# GLOBAL MAC SETTING FOR ANY SPAWNED PROCESSES
# $ENV{VERSIONER_PERL_PREFER_32_BIT} = 'yes' if CP::IsMac();

sub IsWindows { CP::IsWindows() }
sub IsMac { CP::IsMac() }
sub IsLinux { CP::IsLinux() }
sub IsMSYS { CP::IsMSYS() }

our $_linuxterminaltype;
our $_isel3;
our $_systemname;
our $_systemarch;
our $_systemsubname;
our $_systeminfo;
our $_systemzipexe;
our $_systemunzipexe;
our $_systemzipstub;

sub GetSystemInfo {
    if(!$_systeminfo) {
        if(CM::IsWindows()) {
            require Win32;
            my ($name, $data) = Win32::GetOSName();
            $_systeminfo = qq($ENV{PROCESSOR_IDENTIFIER}, $name, $data);
        } elsif(CM::IsMac()) {
            $_systeminfo = qx(uname -mprsv);
        } else {
            $_systeminfo = qx(uname -srvmpio);
        }
    }
    return $_systeminfo;
}

sub GetSystemName { $_systemname }

sub GetSystemSubName { $_systemsubname }

sub GetSystemArchitecture {
    die qq(No Architecture) if !$_systemarch;
    return $_systemarch;
}

sub GetSystemZipExe {
    return $_systemzipexe if $_systemzipexe;
    $_systemzipexe = GetSystemName() . '/' . GetSystemArchitecture() . '/tools/citrusdefl';
    if(CP::IsWindows()) {
        $_systemzipexe .= '.exe';
    }
    print qq(ZIP Exec is $_systemzipexe\n); 
    $_systemzipexe = RF($_systemzipexe);
    $_systemzipexe = CP::GetSystemPath($_systemzipexe);
    return $_systemzipexe;
}

sub GetSystemUnzipExe {
    return $_systemunzipexe if $_systemunzipexe;
    $_systemunzipexe = GetSystemName() . '/' . GetSystemArchitecture() . '/tools/citrusinfl';
    if(CP::IsWindows()) {
        $_systemunzipexe .= '.exe';
    }
    $_systemunzipexe = RF($_systemunzipexe);
    $_systemunzipexe = CP::GetSystemPath($_systemunzipexe);
    return $_systemunzipexe;
}

sub GetSystemZipStub {
    return $_systemzipstub if $_systemzipstub;
    $_systemzipstub = GetSystemName() . '/' . GetSystemArchitecture() . '/tools/usfxstub';
    if(CP::IsWindows()) {
        $_systemzipstub .= '.exe';
    }
    $_systemzipstub = RF($_systemzipstub);
    $_systemzipstub = CP::GetSystemPath($_systemzipstub);
    return $_systemzipstub;
}

sub GetSystemTarExe { return ( CP::IsWindows() && !CP::IsMSYS() ) ? 'bsdtar' : 'tar'; }

sub GetSystemDistID {
    my $distid = GetSystemName();
    my $subname = GetSystemSubName();
    $distid .= '-' . $subname if $subname;
    $distid .= '-' . GetSystemArchName();
    return $distid;
}

# RESET APPCONFIG IF WE ARE PACKAGED

sub IsEL3 {
    return 0 if !CP::IsLinux();
    return $_isel3 if defined( $_isel3 );
    if( CP::IsPackaged() ) {
        $_isel3 = Cava::_Packager::IsEL3();
    } else {
        my $pkg_config = $ENV{PKG_CONFIG} || 'pkg-config';
        if( my $gtkfullver = qx($pkg_config --modversion gtk+-2.0 2>&1) ) {
            if($gtkfullver =~ /^\d+\.(\d+)\.\d+/) {
                my $minver = $1;
                $_isel3 = ( $minver < 4 ) ? 1 : 0;
            } else {
                $_isel3 = 0;
            }
        } else {
            $_isel3 = 0;
        }
    }
    return $_isel3;
}

sub GetLinuxTerminalType {
    return $_linuxterminaltype if $_linuxterminaltype;
    # --preferred gnome
    $_linuxterminaltype = CM_TERMINAL_LINUX_NONE;
    return $_linuxterminaltype if !CM::IsLinux();
    
    if(system('gnome-terminal --version')) {
        if(system('konsole --version')) {
            $_linuxterminaltype = CM_TERMINAL_LINUX_NONE;
        } else {
            $_linuxterminaltype = CM_TERMINAL_LINUX_KONSOLE;
        }
    } else {
        $_linuxterminaltype = CM_TERMINAL_LINUX_GNOME;
    }
    return $_linuxterminaltype;
}

sub GetInstallRoot {
    my( $toproot, $signature ) = @_;
    my $rawpathbuffer = 'SIGNATURE-xxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxnxxxn';
    my $pathbuffer = $rawpathbuffer;
    $pathbuffer =~ s/xxx/wyz/g;
    my $maxpathlen = 90;
    my $installroot = $toproot;
    $pathbuffer =~ s/SIGNATURE/$signature/;
    $installroot .= qq(/$pathbuffer); 
    my $rroot = substr($installroot, 0, $maxpathlen);
    $rroot =~ s/\/$//;
    return $rroot;
}

sub GetStandardRoots {
    my ($trunkroot, $distroot, $packageroot, $buildroot);
    if( CP::IsMSYS() ) {
        $trunkroot = '/c/usr/local/citrusbuild/trunk';
        $distroot = '/c/usr/local/citrusbuild/dist';
        $buildroot = '/c/usr/local/citrusbuild/build';
        $packageroot = '/c/usr/local/citrusbuild/packages';
    } elsif( CP::IsWindows() ) {
        $trunkroot = 'C:/usr/local/citrusbuild/trunk';
        $distroot = 'C:/usr/local/citrusbuild/dist';
        $buildroot = 'C:/usr/local/citrusbuild/build';
        $packageroot = 'C:/usr/local/citrusbuild/packages';
    } else {
        $trunkroot = '/usr/local/citrusbuild/trunk';
        $distroot = '/usr/local/citrusbuild/dist';
        $buildroot = '/usr/local/citrusbuild/build';
        $packageroot = '/usr/local/citrusbuild/packages';
    }
    return ($trunkroot, $distroot, $packageroot, $buildroot, 'http://intranet.dootson.net/svn/citrusperl/trunk' );
}

sub ConcatFiles {
    my($fone, $ftwo, $fout) = @_;
    if ( CP::IsWindows() && !CP::IsMSYS() ) {
        $fone =~ s/\//\\/g;
        $ftwo =~ s/\//\\/g;
        $fout =~ s/\//\\/g;
        return system(qq(copy /B $fone + /B $ftwo $fout));
    } else {
        return system(qq(cat $fone $ftwo > $fout));
    }
}

sub _cm_inititialise {
    $_systemsubname = ( IsEL3() ) ? 'el3' : '';
    
    # -- make system name
    $_systemname = 'linux' if CP::IsLinux();
    $_systemname = 'msw' if CP::IsWindows();
    $_systemname = 'osx' if CP::IsMac();
    die 'operating system not supported' if !$_systemname;
    
}

&_cm_inititialise;

1;
