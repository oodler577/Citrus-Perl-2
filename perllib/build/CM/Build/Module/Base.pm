#########################################################################################
# Package       CM::Build::Module::Base
# Description:  Base Module Builder
# Created       Tue Aug 02 18:54:57 2011
# SVN Id        $Id: Base.pm 73 2012-10-03 02:53:37Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Base;

#########################################################################################

use strict;
use warnings;
use CP::Class;
use base qw( CP::Class );
use CP;
use Cwd;

__PACKAGE__->create_accessors( qw(
    installprefix trunkroot sourcename patches builder wxwidgets perlroot
    libroot citrusos architecture installroot mingwroot flavour
));

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub get_prereq { return @{ [] } }

sub build {
    my $self = shift;
    # clear out the build root
    
    $self->clear_build_directory;
    
    $self->extract_source;
    
    $self->patch_source;
    
    if( $self->builder eq 'eumm' ) {
        $self->do_makefile;
        $self->do_make;
        $self->do_make_test;
        $self->do_make_install;
    } else {
        $self->do_buildfile;
        $self->do_build;
        $self->do_build_test;
        $self->do_build_install;
    }
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $command = qq(perl Makefile.PL PREFIX=$prefix);
    
    system( $command ) and die qq(Failed to Makefile);
}

sub do_make {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make);
    system( $command ) and die qq(Failed to make);
}

sub do_make_test {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make test);
    system( $command ) and die qq(Failed to make test);
}

sub do_make_install {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make install);
    system( $command ) and die qq(Failed to make install);
}

sub do_buildfile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $command = qq(perl Build.PL --prefix=$prefix);
    
    system( $command ) and die qq(Failed to Build file);
}

sub do_build {
    my $self = shift;
    chdir( $self->buildpath );
    my $command = qq(perl Build);
    system( $command ) and die qq(Failed to build);
}

sub do_build_test {
    my $self = shift;
    chdir( $self->buildpath );
    my $command = qq(perl Build test);
    system( $command ) and die qq(Failed to build test);
}

sub do_build_install {
    my $self = shift;
    chdir( $self->buildpath );
    my $command = qq(perl Build install);
    system( $command ) and die qq(Failed to build install);
}

sub extract_source {
    my $self = shift;
    chdir( $self->buildroot );
    my $sourcetar = $self->trunkroot . '/modsource/' . $self->sourcename . '.tar.gz';
    my $tarprog = ( CP::IsWindows() ) ? 'bsdtar' : 'tar';
    my $command = qq($tarprog xvzf $sourcetar);
    system($command) and die qq(Failed to extract $sourcetar);
}

sub patch_source {
    my $self = shift;
    chdir( $self->buildpath );
    
    my $patches = $self->patches;
    return if !$patches;
    
    print qq(Current Working Patch Directory = ) . cwd() . qq(\n);
    
    for my $patch ( @$patches ) {
        my $source = $self->trunkroot . '/modsource/' . $patch;
        File::Copy::copy( $source, $patch);
        my $command = qq(patch -lNp1 --input=$patch);
        system($command) and die qq(Failed to apply patch $patch);
    }
}

sub clear_build_directory {
    my $self = shift;
    CP::PurgeDirectory($self->buildpath);
}

sub buildroot {
    my $self = shift;
    my $buildroot = $self->trunkroot . '/build';
    mkdir ($buildroot, 0777) if !-d $buildroot;
    return $buildroot;
}

sub buildpath {
    my $self = shift;
    
    return $self->buildroot . '/' . $self->sourcename;
}

sub macosx_version_min {
    my $self = shift;

    if( $self->architecture eq 'u32' ) {
        return 10.4;
    } elsif( $self->architecture eq 'i32' ) {
        my ( $sdkversion, $sdkpath  ) = $self->get_max_osk_sdk;
        return ( $sdkversion );
    } else {
        return 10.7;
    }
    
}

sub get_max_osk_sdk {
    my $self = shift;
    my ( $sdkpath, $sdkversion );
    
    my $maxsdkversion;
    my $maxsdkpath;
    
    for my $sdkcheck( qw( 17 16 15 14 13 12 11 10 9 8 7 6 5 4u) ) {
    
        my $sdk2 = qq(/Developer/SDKs/MacOSX10.${sdkcheck}.sdk);
        my $sdk1 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.${sdkcheck}.sdk);
        my $tempsdk = ( -d $sdk2 ) ? $sdk2 : $sdk1;
        if( -d $tempsdk ) {
            $maxsdkpath = $tempsdk;
            $maxsdkversion = '10.' . $sdkcheck;
            last;
        }
    }
    
    if( $self->architecture eq 'u32' ) {
        $sdkversion = '10.4u';
        $sdkpath = qq(/Developer/SDKs/MacOSX10.4u.sdk);
    } else {
        $sdkversion = $maxsdkversion;
        $sdkpath = $maxsdkpath;
    }
    
    return ( wantarray ) ? ( $sdkversion, $sdkpath ) : $sdkversion;
}

sub get_max_osk_min_sdk {
    my $self = shift;
    
    my ( $sdkpath, $sdkversion );
    
    my $maxsdkversion;
    my $maxsdkpath;
    
    for my $sdkcheck( qw( 17 16 15 14 13 12 11 10 9 8 7 6 5 4u) ) {
    
        my $sdk2 = qq(/Developer/SDKs/MacOSX10.${sdkcheck}.sdk);
        my $sdk1 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.${sdkcheck}.sdk);
        my $tempsdk = ( -d $sdk2 ) ? $sdk2 : $sdk1;
        if( -d $tempsdk ) {
            $maxsdkpath = $tempsdk;
            $maxsdkversion = '10.' . $sdkcheck;
            last;
        }
    }
    
    if( $self->architecture eq 'u32' ) {
        $sdkversion = '10.4u';
        $sdkpath = qq(/Developer/SDKs/MacOSX10.4u.sdk);
    } else {
        $sdkversion = $maxsdkversion;
        $sdkpath = $maxsdkpath;
    }
    
    return ( wantarray ) ? ( $sdkversion, $sdkpath ) : $sdkversion;
}

1;
