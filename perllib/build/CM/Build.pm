#########################################################################################
# Package       CM::Build
# Description:  Citrus Dist Builder
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

our $perl_lib_root;

BEGIN {
    if( $^O =~ /msys/i ) {
        $perl_lib_root = '/c/usr/local/citrusbuild/trunk/perllib';
        require CM::Build::MSYS;
    } elsif( $^O =~ /^mswin/i ) {
        $perl_lib_root = 'C:/usr/local/citrusbuild/trunk/perllib';
    } else {
        $perl_lib_root = '/usr/local/citrusbuild/trunk/perllib';
    }
    if( $ENV{CITRUS_BUILDING_RAW} ) {
        require CM::Build::RAW;
    }
}

use lib qq($perl_lib_root/build);
use lib qq($perl_lib_root/cpframework);

$ENV{CP_PERL_CUSTOM_CONFIG_SCRIPT} = qq($perl_lib_root/citrusdevappenv.pl);

#########################################################################################

package CM::Build;

use strict;
use warnings;
require Exporter;
use base qw( Exporter );
use CP;
use CM;
use CP::Class;
use base qw( CP::Class );
use File::Copy::Recursive;
use Cwd;
use UNIVERSAL::require;
use Storable;
use File::Slurp;
use Config;
use File::Copy;
use CM::Build::Config;
use feature qw( switch );
use Try::Tiny;

unless($ENV{CITRUS_BUILDING_RAW} ) {
    require Citrus::Utils::Executable;
}
use Citrus::Dist::Utils::Constant qw( :matchpath );

__PACKAGE__->create_accessors( qw(
    trunkroot distroot buildroot distname perlversion mingwversion releasenumber
    svnrepository packageroot buildingperl architecture flavour signature wxwidgets
    distlongname
    perlsourcetar
    perlsourcepatch
    perlname
    mingwsourcedir
    installroot
    mingwbuilder
    perlinstallroot
    perlpackage
    wincompiler
    fakegccconfig
    citrusos
    macminversion
    macsdk

));

sub new {
    my ($class, $config) = @_;
    
    my %params;
    {
        my ($trunkroot, $distroot, $packageroot, $buildroot, $svn) = CM::GetStandardRoots();
        %params = (
            trunkroot       => $trunkroot,
            distroot        => $distroot,
            distname        => $config->distname,
            distlongname    => $config->distlongname,
            perlversion     => $config->perlversion,
            mingwversion    => $config->mingwversion,
            releasenumber   => $config->releasenumber,
            architecture    => $config->architecture,
            signature       => $config->signature,
            macminversion   => $config->macminversion,
            macsdk          => $config->macsdk,
            svnrepository   => $svn,
            svn             => $svn,
            packageroot     => $packageroot,
            buildroot       => $buildroot,
            flavour         => $config->flavour,
            wxwidgets       => $config->wxwidgets,
        );
    }
    
    $params{citrusos} = ( CM::IsWindows() ) ? 'msw' :  ( CM::IsMac() ) ? 'osx' : 'linux';
        
    $CM::_systemarch = $config->architecture;
    
    $params{perlsourcetar} = qq($params{trunkroot}/perlsource/perl-$params{perlversion}.tar.gz);
    $params{perlsourcepatch} = $params{perlsourcetar};
    my $patchreplace = ( $params{architecture} eq 'u32' ) ? '.patch' : '.patch';
    $params{perlsourcepatch} =~ s/\.tar\.gz$/$patchreplace/;
    
    $params{perlname} = $params{perlversion};
    $params{perlname} =~ s/\.\d+$//;
    $params{perlname} =~ s/\./-/g;
    
    $params{buildingperl} ||= 0;
    
    if( CM::IsWindows ) {
        my $gccbuilderclass = 'CM::Build::MinGW::' . $params{mingwversion};
        $gccbuilderclass->require or die qq(Failed to load MinGW Builder : $!);
        $params{mingwbuilder} = $gccbuilderclass->new();
        $params{mingwsourcedir} = qq($params{trunkroot}/mingwsource/$params{mingwversion});
    }
    
    $params{installroot}     = CM::GetInstallRoot( $params{distroot}, $params{signature} );    
    $params{perlinstallroot} = $params{installroot};
    $params{perlinstallroot} =~ s/\\/\//g;
    
    $params{wincompiler} = 'gcc'; #default
        
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub print_info {
    my $self = shift;
    print qq(Trunk Root = ) . $self->trunkroot . qq(\n);
    print qq(Dist Root = ) . $self->distroot . qq(\n);
    print qq(Dist Name = ) . $self->distname . qq(\n);
    print qq(Perl Version = ) . $self->perlversion . qq(\n);
    print qq(Release Number = ) . $self->releasenumber . qq(\n);
    print qq(Perl Source Tar = ) . $self->perlsourcetar . qq(\n);
    print qq(Perl Source Patch = ) . $self->perlsourcepatch . qq(\n);
    print qq(Perl Name = ) . $self->perlname . qq(\n);
    print qq(Install Root = ) . $self->installroot . qq(\n);
    print qq(Perl Install Root = ) . $self->perlinstallroot . qq(\n);
}

sub targetroot { return $_[0]->installroot; }

sub make_targetroot_paths {
    my $self = shift;
    my @targetpaths = split(/[\\\/]/, $self->targetroot );
    my $targettop = shift @targetpaths;
    $targettop = qq(/$targettop) if( !CP::IsWindows() && ($targettop !~ /^\//) );
    $targettop .= '/' . shift( @targetpaths );
    
    while ( my $addpath = shift(@targetpaths ) ) {
        $targettop .= '/' . $addpath;
        if( !-e $targettop ) {
            mkdir( $targettop, 0777 ) or die qq(Cannot create directory $targettop);
        }
    }
    
}

sub make_packageroot_paths {
    my $self = shift;
    my @targetpaths = split(/[\\\/]/, $self->packageroot );
    my $targettop = shift @targetpaths;
    $targettop = qq(/$targettop) if( !CP::IsWindows() && ($targettop !~ /^\//) );
    $targettop .= '/' . shift( @targetpaths );
    
    while ( my $addpath = shift(@targetpaths ) ) {
        $targettop .= '/' . $addpath;
        if( !-e $targettop ) {
            mkdir( $targettop, 0777 ) or die qq(Cannot create directory $targettop);
        }
    }
}

# make the paths necessary for building

sub make_buildroot_paths {
    my ($self, $verbose) = @_;
    $self->require_windows_msys;
    my @targetpaths = split(/[\\\/]/, $self->buildroot );
    my $targettop = shift @targetpaths;
    $targettop = qq(/$targettop) if( !CP::IsWindows() && ($targettop !~ /^\//) );
    $targettop .= '/' . shift( @targetpaths );
    
    while ( my $addpath = shift(@targetpaths ) ) {
        $targettop .= '/' . $addpath;
        print qq(creating rootpath $targettop\n) if $verbose;
        if( !-e $targettop ) {
            mkdir( $targettop, 0777 ) or die qq(Cannot create directory $targettop);
        }
    }
    return;
}

sub install_mingw {
    my ($self, $verbose) = @_;
    
    $self->require_windows_msys;
    
    my $builder = $self->mingwbuilder;
    
    my $perlroot  = $self->perlinstallroot;
    my $basename  = $builder->headname;
    my $mingwroot = $self->perlinstallroot . '/' . $builder->headname;
           
    if ( -d $mingwroot ) {
       print qq(Removing existing mingw .... \n) if $verbose;
       $self->system_purge_path( $mingwroot );
       die 'failed to remove existing mingw' if -d $mingwroot;
    }
    
    # extract mingw
    print qq(Extracting $basename\n)  if $verbose;
    my $msrc = $self->trunkroot . '/win32/mingwzips/' . $builder->mainzip;
    system(qq(cd $perlroot \&\& 7za x $msrc > /dev/null)) and die qq(failed to extract mingw);
    
    
    print qq(Installing mingw dlls\n) if $verbose;
    
    my $dlls = $builder->perlbin;
    for my $fname( @$dlls ) {
        my $source = qq($mingwroot/bin/$fname);
        my $target = qq($perlroot/bin/$fname);
        system(qq(cp -fP $source $target)) and die qq(failed to copy $fname);
    }
    
    print qq($basename extract complete\n) if $verbose;
    return 1;
}


sub make_dmake {
    my $self = shift;
    return if !$self->mingwbuilder->require_dmake;
    $self->make_targetroot_paths;
    my $dmaketarget = $self->targetroot . '/dmake';
    CP::PurgeDirectory($dmaketarget);
    my $cmd = 'svn export ' . $self->svnrepository . qq(/dmake $dmaketarget);
    system($cmd) and die qq(Failed to export dmake);
    unlink( qq($dmaketarget/updatedmake.pl) );
}

sub make_usfxpackage {
    my ($self, $sourceroot, $sourcepaths, $packagename ) = @_;
    $self->make_packageroot_paths;
    my $targetfile = $self->packageroot . qq(/$packagename);
    unlink( $targetfile );
    
    chdir( $sourceroot );
    my $prelimzip = 'usfxprelim.zip';
    my $zipstub = 'usfxstub';
    
    unlink($prelimzip);
    unlink($zipstub);
    unlink($packagename);
    
    my $zipoptions = ( CP::IsWindows() ) ? ' -qr' : ' -qry';
    my $zipcommand = CM::GetSystemZipExe . $zipoptions;
    $zipcommand .= qq( $prelimzip ) . join(' ', @$sourcepaths);
    print qq(Creating Self Extracting Zip\n);
    system( $zipcommand ) and die qq(Creation of self extractor $packagename failed in deflate);
    File::Copy::copy(CM::GetSystemZipStub, $zipstub);
    # concat
    CM::ConcatFiles($zipstub, $prelimzip, $packagename) and die qq(Creation of self extractor $packagename failed in concat);
    File::Copy::copy($packagename, $targetfile);
    
    chmod(0777, $targetfile);
    
    unlink($prelimzip);
    unlink($zipstub);
    unlink($packagename);
}

sub make_zippackage {
    my ($self, $sourceroot, $sourcepaths, $packagename ) = @_;
    $self->make_packageroot_paths;
    my $targetfile = $self->packageroot . qq(/$packagename);
    unlink( $targetfile );
    
    chdir( $sourceroot );
        
    unlink($targetfile);
    
    my $zipoptions = ( CP::IsWindows() ) ? ' -qr' : ' -qry';
    my $zipcommand = CM::GetSystemZipExe . $zipoptions;
    $zipcommand .= qq( $targetfile ) . join(' ', @$sourcepaths);
    print qq(Creating Distributable Zip\n);
    system( $zipcommand ) and die qq(Creation of Distributable Zip $packagename failed in deflate);
}

sub prepare_perl {
    my ($self, $verbose) = @_;
    $self->require_windows_msys;
    $self->make_buildroot_paths( $verbose );
    
    my $perlbuilddir = $self->buildroot . '/perl-' . $self->perlversion;
    print qq(Perl build directory is $perlbuilddir\n) if $verbose;
    print qq(Deleting Perl build directory......\n) if $verbose;
    $self->system_purge_path($perlbuilddir);
    my $perlinstalldir = $self->perlinstallroot;
    print qq(Perl install directory is $perlinstalldir\n) if $verbose;
    
    if( -d $perlinstalldir ) {
        print qq(Deleting Perl install directory......\n) if $verbose;
        $self->system_purge_path($perlinstalldir);
    }
    
    my $sourcetar   = $self->perlsourcetar;
    my $sourcepatch = $self->perlsourcepatch;
    my $tgttar = 'perlbuild.tar.gz';
    
    my $systemarch = $self->architecture;
    
    chdir( $self->buildroot );
    unlink($tgttar);
    File::Copy::copy($sourcetar, $tgttar) or die qq(Failed to copy perl source);
    
    my $tarcommand = CM::GetSystemTarExe();
    $tarcommand .= qq( xzf $tgttar);
    print qq(Extracting Perl source......\n) if $verbose;
    system($tarcommand) and die qq(Failed to extract perl source);
    
    # patch source
    chdir( $perlbuilddir );
    
    my $patchcontent = File::Slurp::read_file($sourcepatch);
    
    if( CP::IsWindows() ) {
        # replace CITRUS_INSTALL_FOLDER, CITRUS_GCC_HOME, CITRUS_GCC_HOST CITRUS_MSVCTYPE CITRUS_BUILD_GCC_BITS
        my $installfolder = $perlinstalldir;
        $installfolder =~ s/\/c//i; # we are in MSYS
        $installfolder =~ s/\//\\/g;
        $patchcontent =~ s/CITRUS_INSTALL_FOLDER/$installfolder/g;
        
        my $gcchome = $self->installroot . '/' .  $self->mingwbuilder->headname;
        $gcchome =~ s/\/c/C:/;
        $gcchome =~ s/\//\\/g;
        $patchcontent =~ s/CITRUS_GCC_HOME/$gcchome/g;
        
        my $hostinclude = $self->mingwbuilder->hostinclude;
        $patchcontent =~ s/CITRUS_GCC_HOST_INCLUDE/$hostinclude/g;
        
        my $hostlibrary = $self->mingwbuilder->hostlibrary;
        $patchcontent =~ s/CITRUS_GCC_HOST_LIBRARY/$hostlibrary/g;
        
        my $hostbin = $self->mingwbuilder->hostbin;
        $patchcontent =~ s/CITRUS_GCC_HOST_BIN/$hostbin/g;
        
        my $msvctype = ( $systemarch eq 'x86' ) ? 'MSVC60' : 'SDK2003SP1';
        $patchcontent =~ s/CITRUS_MSVCTYPE/$msvctype/g;
        
        # never uncomment WIN64
        my $gccbits = ( $systemarch eq 'x86' ) ? 'WIN64' : '#WIN64';
        $patchcontent =~ s/CITRUS_BUILD_GCC_BITS/$gccbits/g;
        
        # extra flags ( was -m32 / -m64 )
        # my $extrabuildflags = ( $systemarch eq 'x86' ) ? '-D_USE_32BIT_TIME_T' : '';
        my $extrabuildflags = ( $systemarch eq 'x86' ) ? '' : '';
        $patchcontent =~ s/CITRUS_ARCH_FLAGS/$extrabuildflags/g;
        #$patchcontent =~ s/CITRUS_ARCH_FLAGS//g;
        
        ## prefix $gcchome and $dmakedir to our path for gcc build
        
        #if($self->wincompiler eq 'gcc') {
        #    #my $dmakedir = $self->targetroot . '/dmake';
        #    #$dmakedir  =~ s/\//\\/g;
        #    $ENV{PATH} = qq($gcchome\\bin;$ENV{PATH});
        #    print qq(PATH set to : $ENV{PATH}\n);
        #    sleep 5;
        #}
    }
    
    {
        my $targetpatch = qq($perlbuilddir/citrus.patch);
        File::Slurp::write_file($targetpatch, $patchcontent);
    }
    print qq(Patching Perl source......\n) if $verbose;
    my $patchcommand = qq(patch -lNp1 --input=citrus.patch);
    system($patchcommand) and die qq(Failed to patch perl source);
    
    # create the directory structure for the target
    print qq(Creating target directory structure ......\n) if $verbose;
    
    # we need to create the dist directory
    {
               
        my @targetpaths = split(/[\\\/]/, $self->perlinstallroot );
        my $targettop = shift @targetpaths;
        $targettop .= '/' . shift( @targetpaths );
        
        push @targetpaths, 'bin';
        
        while ( my $addpath = shift(@targetpaths ) ) {
            $targettop .= '/' . $addpath;
            if( !-e $targettop ) {
                mkdir( $targettop, 0777 ) or die qq(Cannot create directory $targettop);
            }
        }
    }
    
    if(CP::IsWindows()) {
        $self->install_mingw( $verbose );
    }
    
    my $gotoloc = $self->create_citrus_config( $verbose );
    
    my $msg = 'cd to ' . $gotoloc . ' and run ';
    
    if( CP::IsWindows() ) {
        $msg = qq(From a standard cmd prompt $msg buildperl.bat);
        print $msg . qq(\n);
    } 
    
    return 1;
}

sub make_perl {
    my($self, $noruntests) = @_;
    
    my($perlbuilddir, $perlinstalldir);
    
    
    my $sourcetar   = $self->perlsourcetar;
    my $sourcepatch = $self->perlsourcepatch;
    my $tgttar = 'perlbuild.tar.gz';
    
    my $systemarch = $self->architecture;
    
    chdir( $self->buildroot );
    unlink($tgttar);
    File::Copy::copy($sourcetar, $tgttar) or die qq(Failed to copy perl source);
    
    # tar out
    
    my $tarcommand = CM::GetSystemTarExe();
    $tarcommand .= qq( xvzf $tgttar);
    system($tarcommand) and die qq(Failed to extract perl source);
    
    # patch source
    chdir( $perlbuilddir );
    
    my $patchcontent = File::Slurp::read_file($sourcepatch);
    
    if( CP::IsWindows() ) {
        # replace CITRUS_INSTALL_FOLDER, CITRUS_GCC_HOME, CITRUS_GCC_HOST CITRUS_MSVCTYPE CITRUS_BUILD_GCC_BITS
        my $installfolder = $perlinstalldir;
        $installfolder =~ s/^c://i;
        $installfolder =~ s/\//\\/g;
        $patchcontent =~ s/CITRUS_INSTALL_FOLDER/$installfolder/g;
        
        my $gcchome = $self->installroot . '/' .  $self->mingwbuilder->headname;
        $gcchome =~ s/\//\\/g;
        $patchcontent =~ s/CITRUS_GCC_HOME/$gcchome/g;
        
        my $hostinclude = $self->mingwbuilder->hostinclude;
        $patchcontent =~ s/CITRUS_GCC_HOST_INCLUDE/$hostinclude/g;
        
        my $hostlibrary = $self->mingwbuilder->hostlibrary;
        $patchcontent =~ s/CITRUS_GCC_HOST_LIBRARY/$hostlibrary/g;
        
        my $hostbin = $self->mingwbuilder->hostbin;
        $patchcontent =~ s/CITRUS_GCC_HOST_BIN/$hostbin/g;
        
        my $msvctype = ( $systemarch eq 'x86' ) ? 'MSVC60' : 'SDK2003SP1';
        $patchcontent =~ s/CITRUS_MSVCTYPE/$msvctype/g;
        
        # never uncomment WIN64
        my $gccbits = ( $systemarch eq 'x86' ) ? 'WIN64' : '#WIN64';
        $patchcontent =~ s/CITRUS_BUILD_GCC_BITS/$gccbits/g;
        
        # extra flags ( was -m32 / -m64 )
        # my $extrabuildflags = ( $systemarch eq 'x86' ) ? '-D_USE_32BIT_TIME_T' : '';
        my $extrabuildflags = ( $systemarch eq 'x86' ) ? '' : '';
        $patchcontent =~ s/CITRUS_ARCH_FLAGS/$extrabuildflags/g;
        #$patchcontent =~ s/CITRUS_ARCH_FLAGS//g;
        
        ## prefix $gcchome and $dmakedir to our path for gcc build
        
        if($self->wincompiler eq 'gcc') {
            #my $dmakedir = $self->targetroot . '/dmake';
            #$dmakedir  =~ s/\//\\/g;
            $ENV{PATH} = qq($gcchome\\bin;$ENV{PATH});
            print qq(PATH set to : $ENV{PATH}\n);
            sleep 5;
        }
    }
    
    {
        my $targetpatch = qq($perlbuilddir/citrus.patch);
        File::Slurp::write_file($targetpatch, $patchcontent);
    }
    
    my $patchcommand = qq(patch -lNp1 --input=citrus.patch);
    system($patchcommand) and die qq(Failed to patch perl source);
    
    # temp add libstdc++ to test folder
    if(CP::IsWindows()) {
        $self->mingwbuilder->install_test_gcclibs($self->trunkroot, $self->installroot, $perlbuilddir );
    }
    
    if( !CP::IsWindows() ) {
        # run configure and make
        # configure script is named
        # citrusconfig-5.12.4-osx-sh
        
        my $configname = 'citrusconfig-' . $self->perlversion . '-' . CM::GetSystemName() . '.sh';
        my $sourceconfig = $self->trunkroot . qq(/perlsource/$configname);
        my $configcontent = File::Slurp::read_file($sourceconfig);
        $configcontent =~ s/CITRUS_INSTALL_PATH/$perlinstalldir/g;
        
        my $citrusdefines = '-Dusethreads -Duseithreads';
        if(  $self->architecture =~ /^x64|i64$/ ) {
            $citrusdefines .= ' -Duse64bitall';
        }
        
        $configcontent =~ s/CITRUSDEFINES/$citrusdefines/g;
        
        File::Slurp::write_file($configname, $configcontent);
    
        $ENV{CITRUSPREFIX} = $perlinstalldir;
        
        if(CP::IsMac) {
            if(  $self->architecture eq 'i32' ) {
                my $sdk1 = qq(/Developer/SDKs/MacOSX10.6.sdk);
                my $sdk2 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.6.sdk);
                my $osxSDK = ( -d $sdk2 ) ? $sdk2 : $sdk1;
                $ENV{CITRUSSDK} = $osxSDK;
                $ENV{CITRUSMINVERSION} = '10.6';
                $ENV{CITRUSARCHES} = '-arch i386';
                $ENV{CITRUSGCC} = 'gcc';
                $ENV{CITRUSCPP} = 'g++';
                $ENV{CITRUSLDFLAGS} = '-Wl,-headerpad_max_install_names';
            }
            if(  $self->architecture eq 'i64' ) {
                my $sdk1 = qq(/Developer/SDKs/MacOSX10.6.sdk);
                my $sdk2 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.6.sdk);
                my $osxSDK = ( -d $sdk2 ) ? $sdk2 : $sdk1;
                $ENV{CITRUSSDK} = $osxSDK;
                $ENV{CITRUSMINVERSION} = '10.6';
                $ENV{CITRUSARCHES} = '-arch x86_64';
                $ENV{CITRUSGCC} = 'gcc';
                $ENV{CITRUSCPP} = 'g++';
                $ENV{CITRUSLDFLAGS} = '-Wl,-headerpad_max_install_names';
            }
            if(  $self->architecture eq 'u32' ) {
                $ENV{CITRUSSDK} = '/Developer/SDKs/MacOSX10.4u.sdk';
                $ENV{CITRUSMINVERSION} = '10.4';
                $ENV{CITRUSARCHES} = '-arch ppc -arch i386';
                $ENV{CITRUSGCC} = 'gcc-4.0';
                $ENV{CITRUSCPP} = 'g++-4.0';
                $ENV{CITRUSLDFLAGS} = '-Wl,-headerpad_max_install_names';
            }
        }
        
        system("sh $configname") and die qq(Failed in configure);
        system('make') and die qq(Failed in make);
        system('make test') unless( $noruntests );
        system('make install > perlinstall.log') and die qq(Failed in make install);
        
    } else {
        # change to windir and dmake
        
        # our mingwhome and dmake are already prefixed if required
        
        my $make = ($self->wincompiler eq 'gcc') ? 'dmake' : 'nmake';
        
        #my $buildoptextra = ( ($systemarch eq 'x86') && ( $self->wincompiler eq 'gcc' ) ) ? 'BUILDOPTEXTRA="-D__MSVCRT_VERSION__=0x601 -DWINVER=0x502 -D_WIN32_IE=0x600 -D_WIN32_WINNT=0x502"' : '';
        my $buildoptextra = '';
        chdir('win32');
        
        system(qq($make $buildoptextra)) and die qq(Failed in $make);
        system(qq($make test))  unless( $noruntests );
        system($make . ' install  > perlinstall.log') and die qq( Failed in $make install );
    }
}

sub system_purge_path {
    my($self, $dirpath) = @_;
    if( CP::IsMSYS() ) {
        $dirpath =~ s/^\/(.)/$1:/;
        $dirpath =~ s/\//\\/g;
        system('cmd //c rmdir //S //Q "' . $dirpath . '"');
    } elsif( CP::IsWindows() ) {
        $dirpath =~ s/\//\\/g;
        system('rmdir /S /Q "' . $dirpath . '"');
    } elsif( CP::IsMac() ) {
        system('rm -rf "' . $dirpath . '"');
    } else {
        system('rm -rf ' . $dirpath);
    }
}

sub install_citrus_execsrc {
    # after prereq
    my $self = shift;
    {
        my $targetsourcepath = $self->perlinstallroot   . '/citrus/src';
        CP::PurgeDirectory($targetsourcepath) if -e $targetsourcepath;
        mkdir($targetsourcepath , 0755 );
        
        my $srcsource = $self->trunkroot . '/citrusexec';
        
        my @srcdirs = qw(
            exec
            exec/resource
        );
        
        my @srcfiles = qw(
            citrusenv.c
            citrusprocs.c
            cpwinhelper.c
            main.c
            makefile.gcc
            makefile.linux
            makefile.mac
            resource/citrus.exe.manifest
            resource/citrus.icns
            resource/citrus.ico
            resource/citrus.rc
            resource/helper.exe.manifest
            resource/helper.rc
        );
        
        for my $srcfolder ( @srcdirs ) {
            my $flder = qq($targetsourcepath/$srcfolder);
            mkdir($flder , 0755 );
        }
        
        for my $srcfile ( @srcfiles ) {
            my $src = qq($srcsource/$srcfile);
            my $tgt = qq($targetsourcepath/exec/$srcfile);
            File::Copy::copy($src, $tgt) or die qq(Failed to copy $src : $! );
        }
    }
    
    {
        $self->install_licences;
    }
}


sub make_citrus_wx {
    my $self = shift;
    my $sourceroot = $self->perlinstallroot . '/vendor/lib';
    my $targetroot = $self->perlinstallroot . '/citrus/lib';
    
    my @dirs  = qw( Wx Alien/wxWidgets auto/Wx auto/Alien/wxWidgets );
    my @files = qw( Wx.pm Alien/wxWidgets.pm );
    my @excludes = qw( *.h *.a *.lib include* Wx/Demo*);
    require Citrus::Dist::Utils;
    my $utils = Citrus::Dist::Utils->new;
    
    my $packfile = 'tempwxpack.zip';
    my $packcmd = $utils->get_zip_command($packfile, [ (@dirs, @files) ] , \@excludes);
    
    #my($packcmd, $packfile) = $utils->get_deflate_command_and_file('tempwxpack', [ (@dirs, @files) ] , \@excludes);
    
    unlink(qq($sourceroot/$packfile)) if -f qq($sourceroot/$packfile);
    unlink(qq($targetroot/$packfile)) if -f qq($targetroot/$packfile);
    
    my $restoredir = getcwd();
    chdir($sourceroot);
    
    system($packcmd) and die qq(Failed to create $packfile);
    chdir($restoredir);
    
    File::Copy::copy(qq($sourceroot/$packfile), qq($targetroot/$packfile) );
    
    for my $tdir( @dirs ) {
        CP::PurgeDirectory(qq($targetroot/$tdir));
    }
    
    for my $tfile( @files ) {
        chmod(0644,qq($targetroot/$tfile) );
        unlink( qq($targetroot/$tfile) );
    }
    
    chdir($targetroot);
    
    # create a usfx
    my $installer = $utils->create_usfx(qq($targetroot/myinstall), $packfile);
    system(qq($installer -qo)) and die qq(Failed to inflate $packfile);
    unlink(qq($sourceroot/$packfile)) if -f qq($sourceroot/$packfile);
    unlink(qq($targetroot/$packfile)) if -f qq($targetroot/$packfile);
    unlink($installer) if -f $installer;
    chdir($restoredir);
    
    # do the matchpaths and replaces
    my $citrusroot = $self->perlinstallroot . '/citrus';
    my @citrusfiles    = CP::SlurpDirectory( $citrusroot );
    
    my $findpath    = $self->perlinstallroot . '/vendor';
    my $replacepath = $self->perlinstallroot . '/citrus';
    
    for my $cfile ( @citrusfiles ) {
        my $filename = qq($citrusroot/$cfile);
        $utils->replace_path($filename, $findpath, $replacepath);
    }
    
    # for OSX we want to make all binaries relative to executable
    # so we replace $self->perlinstallroot . '/citrus';
    # with  @executable_path/../../../../citrus
    # Here it is limited to dylibs and bundles which is
    # a special case for the citrus lib
    
    if( CP::IsMac() ) {
        my $searchpath = $self->perlinstallroot . '/citrus';
        $replacepath   = '@executable_path/../../../../citrus';
        for my $cfile ( @citrusfiles ) {
            next if $cfile =~ /libperl\.dylib$/;
            next if $cfile !~ /\.(dylib|bundle)$/;
            my $filepath = qq($citrusroot/$cfile);
            my $filemode = $utils->_get_file_mode_flags( $filepath );
            next if $utils->mode_has_flag($filemode, CITRUS_MATCHPATH_SYMLINK);
            next if $filemode == CITRUS_MATCHPATH_MISSING;
            my $binmode = $utils->mode_has_flag($filemode, CITRUS_MATCHPATH_BINARY);
            if( $binmode ) {
                print qq( ISN-TOOL : $cfile\n);
                $utils->osx_replace_libpath( $filepath, $searchpath, $replacepath );
            }
        }
    }
    # we need Wx::Perl::ProcessStream
    {
        my $sourcepm = $self->trunkroot . '/citrusconfig/perl/ProcessStream.pm';
        my $targetpm = $self->perlinstallroot . '/citrus/lib/Wx/Perl/ProcessStream.pm';
        my @targetdirs = qw(
            citrus/lib/Wx
            citrus/lib/Wx/Perl
        );
        for my $mlib ( @targetdirs ) {
        my $makepath = $self->perlinstallroot . qq(/$mlib);
            if(!-d $makepath ) {
                mkdir( $makepath, 0775 );
            }
        }
        if ( -e $targetpm ) {
            chmod(0644, $targetpm );
            unlink( $targetpm );
        }
        
        File::Copy::copy( $sourcepm, $targetpm ) or die $!;
        chmod(0644, $targetpm );
    }
    
    # for Linux we just need a custom loader
    if( CP::IsLinux() ) {
        my $sourceloader = $self->trunkroot . '/citrusconfig/perl/Custom.pm';
        my $targetloader = $self->perlinstallroot . '/citrus/lib/Wx/Loader/Custom.pm';
        my @targetdirs = qw(
            citrus/lib/Wx
            citrus/lib/Wx/Loader
        );
        for my $mlib ( @targetdirs ) {
        my $makepath = $self->perlinstallroot . qq(/$mlib);
            if(!-d $makepath ) {
                mkdir( $makepath, 0775 );
            }
        }
        
        if ( -e $targetloader ) {
            chmod(0644, $targetloader );
            unlink( $targetloader );
        }
        
        File::Copy::copy( $sourceloader, $targetloader ) or die $!;
        chmod(0644, $targetloader );
    }
}

sub create_citrus_config {
    my ($self, $verbose) = @_;
    $self->require_windows_msys;
    
    # This gets us a base config with which we can build packages.
    # Everything is over written when we first run installbaseconfig.pl
    # from within our built Perl
    
    my $sharebindir      = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/bin';
    my $shareconfigdir   = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/config';
    my $sharetemplatedir = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/template';
    
    my $perlsourceroot      = $self->trunkroot . '/perllib/citrus';
    my $binsourceroot       = $self->trunkroot . '/templates/citrus/bin';
    my $perllibsourceroot   = $self->trunkroot . '/templates/citrus/lib';
    
    my $vendortarget        = $self->perlinstallroot . '/vendor';
    my $perllibtarget       = $self->perlinstallroot . '/lib';
    
    my @makelibs = qw(
        vendor
        vendor/lib
        vendor/bin
        vendor/lib/Citrus
        vendor/lib/CP
        vendor/lib/auto
        vendor/lib/auto/share
        vendor/lib/auto/share/dist
        vendor/lib/auto/share/dist/Citrus
        vendor/lib/auto/share/dist/Citrus/bin
        vendor/lib/auto/share/dist/Citrus/config
        vendor/lib/auto/share/dist/Citrus/template
        vendor/lib/auto/share/dist/Citrus/temp
        vendor/lib/auto/share/dist/Citrus/app
        vendor/lib/auto/share/dist/Citrus/app/res
        vendor/lib/auto/share/dist/Citrus/app/config
        vendor/lib/auto/share/dist/Citrus/app/res/data
        vendor/lib/auto/share/dist/Citrus/app/res/image
        vendor/lib/auto/share/dist/Citrus/app/res/help
        vendor/lib/auto/share/dist/Citrus/app/res/help/en
        site
        site/lib
        site/bin
        cpan
        apps
        apps/scripts
        bin
        lib
        lib/CORE
        build
    );
    
    for my $mlib ( @makelibs ) {
        my $makepath = $self->perlinstallroot . qq(/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
    
    # transfer the perl configs
    
    my @copybinfiles;
    
    if(CP::IsWindows()) {
        @copybinfiles = qw( citrusenv2.bat citrusterm2.bat );
    } elsif(CP::IsMac()) {
        @copybinfiles = qw( citrusenv2.sh );
    } else {
        @copybinfiles = qw( citrusenv2.sh );
    }
    
    for my $copytermfile ( @copybinfiles ) {
        my $srcfile = qq($binsourceroot/$copytermfile);
        my $tgtfile = qq($sharetemplatedir/$copytermfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copytermfile);
        chmod(0755, $tgtfile);
    }
    
    my @copyperlconfigfiles = qw (
        Citrus.pm
    );
    
    for my $copyperlfile ( @copyperlconfigfiles ) {
        my $srcfile = qq($perllibsourceroot/$copyperlfile);
        my $tgtfile = qq($sharetemplatedir/$copyperlfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    }
    
    
    my ($perlmajor, $perlminor, $perlrel) = split(/\./, $self->perlversion);
    
    my $repltargetroot = $self->targetroot;
    if( CP::IsWindows() ) {
        # in msys so subst
        $repltargetroot =~ s/^\/c/C:/;
    }
    my $replperlversion = qq($perlmajor.$perlminor) . sprintf("%02d", $perlrel);
    my $replperlversion3 = $self->perlversion;
    my $replshortversion = qq($perlmajor.$perlminor);
    my $repllongversion = $self->perlversion;    
    my $replrelease = 1 * $self->releasenumber;
    my $replheadpath = $self->installroot;
    if( CP::IsWindows() ) {
        $replheadpath =~ s/^\/c/C:/;
    }
    
    my $replarchitecture = $self->architecture;
    my $replperlname = $self->perlname;
    my $replosname = CM::GetSystemName();
    my $replmingwhead = ( CP::IsWindows() ) ? $self->mingwbuilder->headname : '';
    my $repldistname = $self->distname;
    my $repldistlongname = $self->distlongname;
    my $replflavour = $self->flavour;
    my $replsignature = $self->signature;
    my $replmingwversion = $self->mingwversion;
    my $rbuildersystembits = ( $self->architecture =~ /^x64|i64$/ ) ? '64' : '32';
    my $replbaseenvname = qq(citrusenv${rbuildersystembits}-${replperlname}.bat);
    my $replosxminversion = $self->macminversion;
    my $replosxsdk = $self->macsdk;
    my $replbuildpath = $replheadpath;
    
    {
        my $sourcefile = qq($perllibsourceroot/Citrus.pm);
        my $outtarget = $self->perlinstallroot . '/lib/Citrus.pm';
        my $citrusutils = qq($perlsourceroot/Citrus/Dist/Config.pm);
        require $citrusutils;
        my $wutils = Citrus::Dist::Config->new;
        
        my $fixwidgetcompat = 'C';
        
        my $citrusversion = qq($perlmajor.$perlminor) . sprintf("%03d", $replrelease);
        my $reploshere = $self->citrusos;
        my $compatibility = qq(${replflavour}-${reploshere}-${replarchitecture}-${perlmajor}${perlminor}-$fixwidgetcompat);
        my $gcc = 'gcc';
        if( CP::IsWindows ) {
            $gcc = $self->installroot . '/' .  $self->mingwbuilder->headname . '/bin/gcc.exe';
        }
        my $gccbuildver = qx($gcc -dumpversion);
        $gccbuildver =~ s/[\r\n]//g;
        
        my $outputconfig = {
            Compatibility  => $compatibility,
            VERSION        => $citrusversion,
            Flavour        => $replflavour,
            RootPath       => $replheadpath,
            CreatePath     => $replheadpath,
            BuildPath      => $replbuildpath,
            PerlVersion    => $replperlversion3,
            Version        => $citrusversion,
            Release        => $replrelease,
            DistName       => $repldistname,
            DistLongName   => $repldistlongname,
            GCCVersion     => $gccbuildver,
            GCCRelease     => $replmingwversion,
            Architecture   => $replarchitecture,
            Signature      => $replsignature,
            OSXMinVersion  => $replosxminversion,
            OSXSDK         => $replosxsdk,
            Relocated      => 1,
            CitrusOS       => $reploshere,
        };
        
        $wutils->write_config($outputconfig, $outtarget, $sourcefile );
        
    }
    
    # create the local site customize
    {
        my $sourcecontent = qq(\nuse Citrus;\n\n1;\n);
        my $outtarget = $self->perlinstallroot . '/site/lib/sitecustomize.pl';
        if( -e $outtarget) {
            chmod(0644, $outtarget);
        }
        File::Slurp::write_file($outtarget, $sourcecontent);
        chmod(0644, $outtarget);
    }
    
    my $perlbuilddirectory = '';
    
    # install the vars file
    {
        my @varsfilename = ( CP::IsWindows() )
            ?  qw( citrusenv2.bat citrusvars.bat ) 
            :  qw( citrusenv2.sh citrusvars.sh ) ;
            
        # CITRUS_BUILD_REPLACE_PERLROOT
        # CITRUS_BUILD_REPLACE_MINGWBIN
        
        my $targetroot = $self->perlinstallroot;
        my $sourcefile = qq($binsourceroot/$varsfilename[0]);
        my $targetfile = qq($targetroot/bin/$varsfilename[1]);
        my $defaultmingbin = ( CP::IsWindows() ) ? $self->installroot . '/' . $self->mingwbuilder->headname . '/bin' : '';
        $defaultmingbin =~ s/^\/c/C:/;
        $defaultmingbin =~ s/\//\\/g;
        if( CP::IsWindows() ) {
            $targetroot =~ s/^\/c/C:/;
            $targetroot =~ s/\//\\/g
        }
        
        my $content =  File::Slurp::read_file( $sourcefile );
        $content =~ s/CITRUS_BUILD_REPLACE_PERLROOT/$targetroot/g;
        $content =~ s/CITRUS_BUILD_REPLACE_MINGWBIN/$defaultmingbin/g;
        if( -f $targetfile ) {
            chmod(0700, $targetfile);
            unlink $targetfile;
        }
        File::Slurp::write_file( $targetfile, $content );
        chmod(0755, $targetfile);
        
        # LIVE ENV
        my $livetitle = 'Citrus BUILD ' . $self->perlversion . '.' . $self->releasenumber . ' '
                       . $self->architecture;
        
        # Create Build Scripts
        
        if( CP::IsWindows() ) {
            my $buildperlsource = $self->trunkroot . '/templates/citrus/build/buildperl.bat';
            my $buildperltarget = $self->perlinstallroot . '/build/buildperl.bat';
            my $batcontent =  File::Slurp::read_file( $buildperlsource );
            my $mingpath = $self->installroot . '/' .  $self->mingwbuilder->headname . '/bin';
            $mingpath =~ s/^\/c/C:/;
            $mingpath =~ s/\//\\/g;
            my $winbuilddirectory = $self->buildroot . '/perl-' . $self->perlversion . '/win32';
            $winbuilddirectory =~ s/^\/c/C:/;
            $winbuilddirectory =~ s/\//\\/g;
            $batcontent =~ s/REPLACE_MINGW_PATH/$mingpath/;
            $batcontent =~ s/REPLACE_CITRUS_BUILD_DIRECTORY/$winbuilddirectory/;
            if( -f $buildperltarget ) {
                chmod(0700, $buildperltarget);
                unlink $buildperltarget;
            }
            File::Slurp::write_file( $buildperltarget, $batcontent );
            chmod(0755, $buildperltarget);
            
            $perlbuilddirectory = $self->perlinstallroot . '/build';
            $perlbuilddirectory =~ s/^\/c/C:/;
            $perlbuilddirectory =~ s/\//\\/g;
        } else {
            # install a config file and run make maketest install
            my $perlinstalldir = $self->perlinstallroot;
            my $configname = 'citrusconfig-' . $self->perlversion . '-' . CM::GetSystemName() . '.sh';
            my $sourceconfig = $self->trunkroot . qq(/templates/citrus/build/$configname);
            my $configcontent = File::Slurp::read_file($sourceconfig);
            $configcontent =~ s/CITRUS_INSTALL_PATH/$perlinstalldir/g;
            
            my $citrusdefines = '-Dusethreads -Duseithreads';
            if(  $self->architecture =~ /^x64|i64$/ ) {
                $citrusdefines .= ' -Duse64bitall';
            }
            $configcontent =~ s/CITRUSDEFINES/$citrusdefines/g;
            
            File::Slurp::write_file($configname, $configcontent);
            
            $ENV{CITRUSPREFIX} = $perlinstalldir;
            
            if(CP::IsMac) {
                $ENV{CITRUSSDK} = $self->macsdk;
                $ENV{CITRUSMINVERSION} = $self->macminversion;
                $ENV{MACOSX_DEPLOYMENT_TARGET} = $self->macminversion;
                $ENV{CITRUSLDFLAGS} = '-Wl,-headerpad_max_install_names';
                $ENV{CITRUSARCHES} = '-arch x86_64';
                $ENV{CITRUSGCC} = 'gcc';
                $ENV{CITRUSCPP} = 'g++';
                if(  $self->architecture eq 'u32' ) {
                    $ENV{CITRUSGCC} = 'gcc-4.0';
                    $ENV{CITRUSCPP} = 'g++-4.0';
                    $ENV{CITRUSARCHES} = '-arch ppc -arch i386';
                } elsif(  $self->architecture eq 'i32' ) {
                    $ENV{CITRUSARCHES} = '-arch i386';
                }
            }
            
            if($self->flavour eq 'el3') {
                # distribute the std c++ lib
                my $libfile = 'libstdc++.so.5.0.7';
                my $srclib = $self->trunkroot . qq(/libsource/linux/x86/el3lib/$libfile);
                my $tgtlib = $self->perlinstallroot . qq(/lib/CORE/$libfile);
                my $slink = $self->perlinstallroot . qq(/lib/CORE/libstdc++.so.5);
                
                if( -e $tgtlib ) {
                    chmod(0644, $tgtlib);
                    unlink $tgtlib;
                }
                File::Copy::copy($srclib, $tgtlib) or die qq(Failed to copy el3 libstdc++ : $!);
                my $mode = (stat($srclib))[2];
                chmod($mode, $tgtlib);
                symlink( $libfile, $slink );
            }
            
            my $buildunixdir = $self->buildroot . '/perl-' . $self->perlversion;
            chdir $buildunixdir;
            system("sh $configname") and die qq(Failed in configure);
            system('make') and die qq(Failed in make);
            
            if( CP::IsMac() ) {
                # Mac build is not configured for a shared lib so we have
                # to put it in final destination for dylib loader to work
                # during tests
                my $libperlsource = qq($buildunixdir/libperl.dylib);
                my $libperltarget = $self->perlinstallroot . qq(/lib/CORE/libperl.dylib);
                File::Copy::copy($libperlsource, $libperltarget) or die qq(Failed to copy libperl.dylib : $!);
            }
            system('make test') and die qq(Failed in make test);
            system('make install > perlinstall.log') and die qq(Failed in make install);
        }
    }
    
    # get a base term from which we can build packages
    # in windows
    
    if(CP::IsWindows()){
        my $trunkroot = $self->trunkroot;
        my $osname = CM::GetSystemName();
        my $archname = $self->architecture;
        my $binsource = qq(${trunkroot}/templates/citrus/bin);
        my $bintarget = $self->perlinstallroot . '/bin';
        my $pathtoperl = $self->perlinstallroot . '/bin/perl';
        $pathtoperl =~ s/^\/c/C:/;
        $pathtoperl =~ s/\//\\/g;

        my $srcfile = qq($binsource/citrusterm2.bat);
        my $tgtfile = qq($bintarget/citrusterm.bat);
        
        my $nvarfile = qq($bintarget/citrusvars.bat);
        $nvarfile =~ s/^\/c/C:/;
        $nvarfile =~ s/\//\\/g;
        my $workdir = $self->perlinstallroot;
        $workdir =~ s/^\/c/C:/;
        $workdir =~ s/\//\\/g;
        my $title = 'CitrusPerl ' . $self->perlversion . '.' . $self->releasenumber . ' '
                   . $self->architecture;
        
        my $outcontent = File::Slurp::read_file( $srcfile );
        $outcontent =~ s/CITRUS_BUILD_REPLACE_ENVARS/$nvarfile/g;
        $outcontent =~ s/CITRUS_BUILD_REPLACE_TITLE/$title/g;
        $outcontent =~ s/CITRUS_BUILD_REPLACE_WORKINGDIR/$workdir/g;
        File::Slurp::write_file( $tgtfile, $outcontent );
        
    }
    
    return $perlbuilddirectory;
}


sub __create_citrus_config {
    my $self = shift;
    
    my $cptrunk = ( CP::IsWindows ) ? 'C:/Projects/CP/trunk' : '/usr/local/CP/trunk';
    
    my $sharebindir      = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/bin';
    my $shareconfigdir   = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/config';
    my $sharetemplatedir = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/template';
    
    my $perlsourceroot      = $self->trunkroot . '/citrusconfig/perl';
    my $binsourceroot       = $self->trunkroot . '/citrusconfig/bin';
    my $perllibsourceroot   = $self->trunkroot . '/perl';
    my $citruslibsourceroot = $self->trunkroot . '/citrusapp';
    my $cpsourceroot        = $cptrunk;
    my $citrustarget        = $self->perlinstallroot . '/citrus';
    my $vendortarget        = $self->perlinstallroot . '/vendor';
    my $perllibtarget       = $self->perlinstallroot . '/lib';
    
    # cleanup
    {
        my $destroydir = $self->perlinstallroot . '/lib/Citrus';
        CP::PurgeDirectory( $destroydir ) if -d $destroydir;
        $destroydir =  $self->perlinstallroot . '/lib/auto/share/dist/Citrus';
        CP::PurgeDirectory( $destroydir ) if -d $destroydir;
        #$destroydir =  $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus';
        #CP::PurgeDirectory( $destroydir ) if -d $destroydir;
        #$destroydir =  $self->perlinstallroot . '/vendor/lib/Citrus';
        #CP::PurgeDirectory( $destroydir ) if -d $destroydir;
        #$destroydir =  $self->perlinstallroot . '/vendor/lib/CP';
        #CP::PurgeDirectory( $destroydir ) if -d $destroydir;
        $destroydir =  $self->perlinstallroot . '/vendor';
        CP::PurgeDirectory( $destroydir, 1 );
    }
    
    my @makelibs = qw(
        vendor
        vendor/lib
        vendor/bin
        vendor/lib/Citrus
        vendor/lib/CP
        vendor/lib/auto
        vendor/lib/auto/share
        vendor/lib/auto/share/dist
        vendor/lib/auto/share/dist/Citrus
        vendor/lib/auto/share/dist/Citrus/bin
        vendor/lib/auto/share/dist/Citrus/config
        vendor/lib/auto/share/dist/Citrus/template
        vendor/lib/auto/share/dist/Citrus/temp
        vendor/lib/auto/share/dist/Citrus/app
        vendor/lib/auto/share/dist/Citrus/app/res
        vendor/lib/auto/share/dist/Citrus/app/config
        vendor/lib/auto/share/dist/Citrus/app/res/data
        vendor/lib/auto/share/dist/Citrus/app/res/image
        vendor/lib/auto/share/dist/Citrus/app/res/help
        vendor/lib/auto/share/dist/Citrus/app/res/help/en
        citrus
        citrus/lib
        citrus/bin
        citrus/dll
        citrus/appdll
        site
        site/lib
        site/bin
        cpan
        apps
        apps/scripts
        lib/Citrus
    );
    
    if( CP::IsWindows() ) {
        push @makelibs, ( qw( apps/CPerlDepExec  apps/CPerlDepExec/site apps/CPerlDepExec/site/lib ) );
    }
    
    for my $mlib ( @makelibs ) {
        my $makepath = $self->perlinstallroot . qq(/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
    
    # transfer the perl configs
    
    my @copybinfiles;
    
    if(CP::IsWindows()) {
        @copybinfiles = qw( citrusenv2.bat citrusterm2.bat );
    } elsif(CP::IsMac()) {
        @copybinfiles = qw( citrusenv2.sh );
    } else {
        @copybinfiles = qw( citrusenv2.sh );
    }
    
    for my $copytermfile ( @copybinfiles ) {
        my $srcfile = qq($binsourceroot/$copytermfile);
        my $tgtfile = qq($sharetemplatedir/$copytermfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copytermfile);
        chmod(0755, $tgtfile);
    }
    
    my @copyperlconfigfiles = qw (
        Citrus.pm
    );
    
    for my $copyperlfile ( @copyperlconfigfiles ) {
        my $srcfile = qq($perlsourceroot/$copyperlfile);
        my $tgtfile = qq($sharetemplatedir/$copyperlfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    }
    
    my @copyperlconfiglibfiles = qw(
        Citrus/Lib.pm  
    );
    
    for my $copyperlfile ( @copyperlconfiglibfiles ) {
        my $srcfile = qq($perlsourceroot/$copyperlfile);
        my $tgtfile = qq($perllibtarget/$copyperlfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    }
    
    # select Citrus Files To priv lib
    my @copycitrusprivlibfiles = qw (
        Citrus/Perl.pm
    );
    
    {
        for my $copyperlfile ( @copycitrusprivlibfiles ) {
            my $srcfile = qq($cptrunk/lib/$copyperlfile);
            my $tgtfile = qq($perllibtarget/$copyperlfile);
            File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
        }
    }
    
    # All Citrus Files To Citrus lib
    my @copyperlcitrusfiles = qw (
        
    );
    
    {
        for my $copyperlfile ( @copyperlcitrusfiles ) {
            my $srcfile = qq($perllibsourceroot/$copyperlfile);
            my $tgtfile = qq($citrustarget/$copyperlfile);
            File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
        }
    }
    
    # Put CP Files in Vendor Lib
    
    my @copycpfiles = qw (
        CP.pm
    );
    
    {
        for my $copyperlfile ( @copycpfiles ) {
            my $srcfile = qq($cpsourceroot/lib/$copyperlfile);
            my $tgtfile = qq($vendortarget/lib/$copyperlfile);
            File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
        }
    }
    
    {
        my $sourcedir = qq($cpsourceroot/lib/CP);
        my $targetdir = qq($vendortarget/lib/CP);
        File::Copy::Recursive::dircopy($sourcedir, $targetdir);
    }
    
    my ($perlmajor, $perlminor, $perlrel) = split(/\./, $self->perlversion);
    
    my $repltargetroot = $self->targetroot;
    my $replperlversion = qq($perlmajor.$perlminor) . sprintf("%02d", $perlrel);
    my $replperlversion3 = $self->perlversion;
    my $replshortversion = qq($perlmajor.$perlminor);
    my $repllongversion = $self->perlversion;    
    my $replrelease = 1 * $self->releasenumber;
    my $replheadpath = $self->installroot;
    my $replarchitecture = $self->architecture;
    my $replperlname = $self->perlname;
    my $replosname = CM::GetSystemName();
    my $replmingwhead = ( CP::IsWindows() ) ? $self->mingwbuilder->headname : '';
    my $repldistname = $self->distname;
    my $repldistlongname = $self->distlongname;
    my $replflavour = $self->flavour;
    my $replsignature = $self->signature;
    my $replmingwversion = $self->mingwversion;
    my $rbuildersystembits = ($Config{ptrsize} == 4) ? '32' : '64';
    my $replbaseenvname = qq(citrusenv${rbuildersystembits}-${replperlname}.bat);
    my $replosxminversion = $self->macminversion;
    my $replosxsdk = $self->macsdk;
    my $replbuildpath = $replheadpath;
    
    {
        my $sourcefile = qq($perlsourceroot/Citrus.pm);
        my $outtarget = $self->perlinstallroot . '/lib/Citrus.pm';
        my $citrusutils = qq($citruslibsourceroot/lib/Citrus/Dist/Config.pm);
        require $citrusutils;
        my $wutils = Citrus::Dist::Config->new;
        
        #my $sourcecontent = File::Slurp::read_file($sourcefile);
        
        # split versions
        #my $splitpoint = int( length($replheadpath) / 2);
        #my $headpath_a = substr($replheadpath, 0, $splitpoint);
        #my $headpath_b = substr($replheadpath, $splitpoint);
        
        my $fixwidgetcompat = 'B';
        my $citrusversion = qq($perlmajor.$perlminor) . sprintf("%03d", $replrelease);
        my $reploshere = $self->citrusos;
        my $compatibility = qq(${replflavour}-${reploshere}-${replarchitecture}-${perlmajor}${perlminor}-$fixwidgetcompat);
        my $gcc = 'gcc';
        if( CP::IsWindows ) {
            $gcc = $self->installroot . '/' .  $self->mingwbuilder->headname . '/bin/gcc.exe';
        }
        my $gccbuildver = qx($gcc -dumpversion);
        chomp($gccbuildver);
        
        my $outputconfig = {
            Compatibility  => $compatibility,
            VERSION        => $citrusversion,
            Flavour        => $replflavour,
            RootPath       => $replheadpath,
            CreatePath     => $replheadpath,
            BuildPath      => $replbuildpath,
            PerlVersion    => $replperlversion3,
            Version        => $citrusversion,
            Release        => $replrelease,
            DistName       => $repldistname,
            DistLongName   => $repldistlongname,
            GCCVersion     => $gccbuildver,
            GCCRelease     => $replmingwversion,
            Architecture   => $replarchitecture,
            Signature      => $replsignature,
            OSXMinVersion  => $replosxminversion,
            OSXSDK         => $replosxsdk,
            Relocated      => 1,
            CitrusOS       => $reploshere,
        };
        
        $wutils->write_config($outputconfig, $outtarget, $sourcefile );
        
    }
    
    if(CP::IsMac()) {
        my $sourcefile = qq($perlsourceroot/Config_osx.pm);
        my $outtarget = $self->perlinstallroot . '/vendor/lib/Config_osx.pm';
        unlink($outtarget);
        File::Copy::copy($sourcefile, $outtarget) or die qq(Failed to copy Config_osx : $!);
    }
    
    # create the local site customize
    {
        my $sourcecontent = qq(\nuse Citrus;\n\n1;\n);
        my $outtarget = $self->perlinstallroot . '/site/lib/sitecustomize.pl';
        if( -e $outtarget) {
            chmod(0644, $outtarget);
        }
        File::Slurp::write_file($outtarget, $sourcecontent);
        chmod(0644, $outtarget);
    }
    
    # create the distcreation config
    {
        #my $sourcecontent = qq(# Edit the two values 'distname' and 'release' before calling\n# 'createperldist' to create your own distribution\n#\n# distname=MyName - some name other than Citrus\n#\n# release=10 - increment it when you make a new release\n\ndistname=Citrus\nrelease=10\n);
        my $outtarget = $self->perlinstallroot . '/bin/distribution.conf';
        #File::Slurp::write_file($outtarget, $sourcecontent);
        unlink($outtarget);
    }
        
    # install CPAN configs
    {
        my $trunkroot = $self->trunkroot;
        my $perlver = $self->perlversion;
        $perlver =~ s/\./-/g;
        my $osname = CM::GetSystemName();
        my $archname = $self->architecture;
        
        my $configsource = qq(${trunkroot}/citrusconfig/config/config-${perlver}-${osname}-${archname}.pm);
        
        my $creprootforward = $self->perlinstallroot;
        my $creprootdoubleback = $creprootforward;
        $creprootdoubleback =~ s/\//\\\\/g;
        
        my $vendorcrepmakeplarg = qq(PREFIX=${creprootforward}/vendor);
        my $vendorcrepbuildplarg = qq(--prefix=${creprootforward}/vendor);
        
        my $privlibcrepmakeplarg = qq(PREFIX=${creprootforward});
        my $privlibcrepbuildplarg = qq(--prefix=${creprootforward});
        
        my $sitelibcrepmakeplarg = qq(PREFIX=${creprootforward}/site);
        my $sitelibcrepbuildplarg = qq(--prefix=${creprootforward}/site);
        
        my $packlibcrepmakeplarg  = qq(PREFIX=${creprootforward}/package);
        my $packlibcrepbuildplarg = qq(--prefix=${creprootforward}/package);
        
        my $basecontent = File::Slurp::read_file( $configsource );
        
        $basecontent =~ s/CITRUS_PERLROOT_FORWARD/$creprootforward/g;
        $basecontent =~ s/CITRUS_PERLROOT_DOUBLEBACK/$creprootdoubleback/g;
        
        my $vendorcontent  = $basecontent;
        my $privlibcontent = $basecontent;
        my $sitelibcontent = $basecontent;
        my $packlibcontent = $basecontent;
        
        $basecontent =~ s/CITRUS_MAKEPL_ARG//g;
        $basecontent =~ s/CITRUS_BUILDPL_ARG//g;
        
        $vendorcontent =~ s/CITRUS_MAKEPL_ARG/$vendorcrepmakeplarg/g;
        $vendorcontent =~ s/CITRUS_BUILDPL_ARG/$vendorcrepbuildplarg/g;
        
        $privlibcontent =~ s/CITRUS_MAKEPL_ARG/$privlibcrepmakeplarg/g;
        $privlibcontent =~ s/CITRUS_BUILDPL_ARG/$privlibcrepbuildplarg/g;
        
        $sitelibcontent =~ s/CITRUS_MAKEPL_ARG/$sitelibcrepmakeplarg/g;
        $sitelibcontent =~ s/CITRUS_BUILDPL_ARG/$sitelibcrepbuildplarg/g;
        
        $packlibcontent =~ s/CITRUS_MAKEPL_ARG/$packlibcrepmakeplarg/g;
        $packlibcontent =~ s/CITRUS_BUILDPL_ARG/$packlibcrepbuildplarg/g;
        
        my $configfilepath = $self->perlinstallroot . '/lib/CPAN/Config.pm';
        my $vendorfilepath  = qq($shareconfigdir/configvendor.pm);
        my $privlibfilepath = qq($shareconfigdir/configprivlib.pm);
        my $sitelibfilepath = qq($shareconfigdir/configsitelib.pm);
        my $packlibfilepath = qq($shareconfigdir/configpacklib.pm);
        
        unlink($configfilepath);
        unlink($vendorfilepath);
        unlink($privlibfilepath);
        unlink($sitelibfilepath);
        unlink($packlibfilepath);
        
        File::Slurp::write_file( $configfilepath,  $basecontent );
        File::Slurp::write_file( $vendorfilepath,  $vendorcontent );
        File::Slurp::write_file( $sitelibfilepath, $sitelibcontent );
        File::Slurp::write_file( $privlibfilepath, $privlibcontent );
        File::Slurp::write_file( $packlibfilepath, $packlibcontent );
    }
    
    # install the vars file
    {
        my @varsfilename = ( $^O =~ /^mswin/i )
            ?  qw( citrusenv2.bat citrusvars.bat ) 
            :  qw( citrusenv2.sh citrusvars.sh ) ;
            
        # CITRUS_BUILD_REPLACE_PERLROOT
        # CITRUS_BUILD_REPLACE_MINGWBIN
        
        my $targetroot = $self->perlinstallroot;
        my $sourcefile = qq($sharetemplatedir/$varsfilename[0]);
        my $targetfile = qq($targetroot/bin/$varsfilename[1]);
        my $defaultmingbin = ( CP::IsWindows() ) ? $self->installroot . '/' . $self->mingwbuilder->headname . '/bin' : '';
        $defaultmingbin =~ s/\//\\/g;
        $targetroot =~ s/\//\\/g if ( $^O =~ /^mswin/i );
        
        my $content =  File::Slurp::read_file( $sourcefile );
        $content =~ s/CITRUS_BUILD_REPLACE_PERLROOT/$targetroot/g;
        $content =~ s/CITRUS_BUILD_REPLACE_MINGWBIN/$defaultmingbin/g  if ( $^O =~ /^mswin/i );
        if( -f $targetfile ) {
            chmod(0700, $targetfile);
            unlink $targetfile;
        }
        File::Slurp::write_file( $targetfile, $content );
        chmod(0755, $targetfile);
        
        # LIVE ENV
        my $livetitle = 'Citrus BUILD ' . $self->perlversion . '.' . $self->releasenumber . ' '
                       . $self->architecture;
        
        if( CP::IsWindows() ) {
            my $envliveaddpath = $self->trunkroot . '/perl/res/msw/' . $replarchitecture . '/tools;' . $self->trunkroot .'/wingnu';
            $envliveaddpath =~ s/\//\\/g;
            my $envlivetitle = $livetitle;
            my $envlivetarget = $self->trunkroot . '/env/live/' . $self->signature . '.bat';
            my $envliveworkingdir = $self->trunkroot . '/perl/bin';
            my $outcontent = File::Slurp::read_file( qq($binsourceroot/livecitrusterm.bat) );
            unlink($envlivetarget);
            my $citrusenvvarsbat = $self->perlinstallroot . '/bin/citrusvars.bat';
            $citrusenvvarsbat =~ s/\//\\/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENV/$citrusenvvarsbat/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_ADD_PATH/$envliveaddpath/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_TITLE/$envlivetitle/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_CD/$envliveworkingdir/g;
            File::Slurp::write_file($envlivetarget, $outcontent);
        } else {
            my $envlivetarget = $self->trunkroot . '/env/live/' . $self->signature . '.sh';
            my $outcontent = File::Slurp::read_file( qq($binsourceroot/livecitrusvars.sh) );
            my $varsfile = qq($targetroot/bin/$varsfilename[1]);
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENV/$varsfile/g;
            File::Slurp::write_file($envlivetarget, $outcontent);
        }
        
    }
    
    # install batch wrapped perl commands on Windows
    
    if(CP::IsWindows()){
        my $trunkroot = $self->trunkroot;
        my $osname = CM::GetSystemName();
        my $archname = $self->architecture;
        my $binsource = qq(${trunkroot}/citrusconfig/bin);
        my $bintarget = $self->perlinstallroot . '/bin';
        my $vendorbintarget = $self->perlinstallroot . '/vendor/bin';
       
        my $pathtoperl = $self->perlinstallroot . '/bin/perl';
        $pathtoperl =~ s/\//\\/g;
       
        for my $filename (qw( createimplib.bat createimplibstdcall.bat setgccpath.bat )) {
            my $srcfile = qq($binsource/$filename);
            my $tgtfile = qq($vendorbintarget/$filename);
            my $outcontent = File::Slurp::read_file( $srcfile );
            $outcontent =~ s/CITRUS_PERL_ROOT/$pathtoperl/g;
            File::Slurp::write_file( $tgtfile, $outcontent );
        }
        
        # put the citrus term in
        {
            my $srcfile = qq($binsource/citrusterm2.bat);
            my $tgtfile = qq($bintarget/citrusterm.bat);
            
            my $nvarfile = qq($bintarget/citrusvars.bat);
            $nvarfile =~ s/\//\\/g;
            my $workdir = $self->perlinstallroot;
            $workdir =~ s/\//\\/g;
            my $title = 'CitrusPerl ' . $self->perlversion . '.' . $self->releasenumber . ' '
                       . $self->architecture;
            
            my $outcontent = File::Slurp::read_file( $srcfile );
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENVARS/$nvarfile/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_TITLE/$title/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_WORKINGDIR/$workdir/g;
            File::Slurp::write_file( $tgtfile, $outcontent );
        }
    }
    
    # install zip unzip usfxstub
    
    {
        my $trunkroot = $self->trunkroot;
        my $perlver = $self->perlversion;
        $perlver =~ s/\./-/g;
        my $osname = CM::GetSystemName();
        my $archname = CM::GetSystemArchitecture();
        
        my $sourceroot = qq($trunkroot/perl/res/$osname/$archname/tools);
        
        my @sources = qw( citrusdefl citrusinfl usfxstub );
        
        for my $filename ( @sources ) {
            $filename .= '.exe' if CP::IsWindows();
            my $sourcepath = qq($sourceroot/$filename);
            my $targetpath = qq($sharebindir/$filename);
            File::Copy::copy($sourcepath, $targetpath) or die qq(Failed to install $filename : $!);
            chmod(0755, $targetpath);
        }
    }
    
    # create the app dir content
    {
        if( CP::IsMac ) {
            # need to create the specified libperl copies
            my $anystandardtarget = $self->perlinstallroot . '/citrus/dll/libperl.dylib';
            my $anyapptarget = $self->perlinstallroot . '/citrus/appdll/libperl.dylib';
            my $sourcelibperl = $self->perlinstallroot . '/lib/CORE/libperl.dylib';
            for my $target ( $anystandardtarget, $anyapptarget ) {
                chmod(0666, $target ) if -f $target;
                unlink $target if -f $target;
                File::Copy::copy($sourcelibperl, $target);
            }
            my $idapp      = '@executable_path/../../../../citrus/appdll/libperl.dylib';
            my $idstandard = '@executable_path/../citrus/dll/libperl.dylib';
            
            my $libperlperms = (stat $sourcelibperl)[2];
            chmod(0700, $anystandardtarget);
            my $updateidcommand = 'install_name_tool -id ' . $idstandard . ' "' . $anystandardtarget . '"';
            qx($updateidcommand);
            chmod($libperlperms, $anystandardtarget);
            chmod(0700, $anyapptarget);
            $updateidcommand = 'install_name_tool -id ' . $idapp . ' "' . $anyapptarget . '"';
            qx($updateidcommand);
            chmod($libperlperms, $anyapptarget);
        }
        if( CP::IsWindows ) {
            my $libgccname = 'libgcc_s_sjlj-1.dll';
            my $libstdcname = 'libstdc++-6.dll';
            my $sourcelibgcc = $self->installroot . '/' .  $self->mingwbuilder->headname . '/bin/' . $libgccname;
            my $sourcelibstdcpp = $self->installroot . '/' .  $self->mingwbuilder->headname . '/bin/' . $libstdcname;
            my $targetlibgcc = $self->perlinstallroot . '/apps/CPerlDepExec/' . $libgccname;
            my $targetlibstdcpp = $self->perlinstallroot . '/apps/CPerlDepExec/' . $libstdcname;
            my $perlnumber = $self->perlname;
            $perlnumber =~ s/-//g;
            my $libperl = qq(perl${perlnumber}.dll);
            my $sourcelibperl  = $self->perlinstallroot . qq(/bin/$libperl);
            my $targetlibperl  = $self->perlinstallroot . qq(/apps/CPerlDepExec/$libperl);
            my $targetmanifest = $self->perlinstallroot . qq(/apps/CPerlDepExec/CPerlDepExec.manifest);
            my $sourcemanifest = $self->trunkroot . '/citrusconfig/bin/CPerlDepExec.manifest';
            
            for my $item ( [ $sourcelibgcc, $targetlibgcc ],
                           [ $sourcelibstdcpp, $targetlibstdcpp ],
                           [ $sourcelibperl, $targetlibperl ]
                          ) {
                if( -f $item ->[1] ) {
                    chmod( 0700, $item->[1] );
                    unlink $item->[1];
                    die qq(Could not remove $item->[1]) if -f $item->[1];
                }
                File::Copy::copy($item->[0], $item->[1]) or die qq(Could not copy $item->[0] : $!);
                chmod(0444, $item->[1]);
            }
            my $arch = ( $Config::Config{ptrsize} == 8 ) ? 'amd64' : 'x86';
            my $content = File::Slurp::read_file($sourcemanifest);
            $content =~ s/REPLACEPERLDLL/$libperl/g;
            $content =~ s/REPLACEARCHITECTURE/$arch/g;
            if( -f $targetmanifest ) {
                chmod( 0600, $targetmanifest );
                unlink $targetmanifest;
                die qq(Could not remove $targetmanifest) if -f $targetmanifest;
            }
            File::Slurp::write_file($targetmanifest, $content);
            chmod( 0444, $targetmanifest);
            
            my $customizetarget = $self->perlinstallroot . '/apps/CPerlDepExec/site/lib/sitecustomize.pl';
            my $customizesource = $self->trunkroot . '/citrusconfig/perl/sitecustomize.pl';
            my $replcustomroot = $self->perlinstallroot;
            $content = File::Slurp::read_file($customizesource);
            $content =~ s/REPLACECITRUSROOT/$replcustomroot/g;
            if( -f $customizetarget ) {
                chmod( 0600, $customizetarget );
                unlink $customizetarget;
                die qq(Could not remove $customizetarget) if -f $customizetarget;
            }
            File::Slurp::write_file($customizetarget, $content);
            chmod( 0444, $customizetarget);
            
        }
    }
    if($self->flavour eq 'el3') {
        # distribute the std c++ lib
        my $libfile = 'libstdc++.so.5.0.7';
        my $srclib = $self->trunkroot . qq(/libsource/linux/x86/el3lib/$libfile);
        my $tgtlib = $self->perlinstallroot . qq(/lib/CORE/$libfile);
        my $slink = $self->perlinstallroot . qq(/lib/CORE/libstdc++.so.5);
        
        if( -e $tgtlib ) {
            chmod(0644, $tgtlib);
            unlink $tgtlib;
        }
        File::Copy::copy($srclib, $tgtlib) or die qq(Failed to copy el3 libstdc++ : $!);
        my $mode = (stat($srclib))[2];
        chmod($mode, $tgtlib);
        symlink( $libfile, $slink );
    }

    # install licenses
    #{
    #    $self->install_licences;
    #}
}

sub make_help {
    my $self = shift;
    my $helpsource = $self->trunkroot . '/helpproject/citrusutilities.htb';
    my $targethelpfolder = $self->trunkroot . '/citrusapp/lib/auto/share/dist/Citrus/app/res/help/en';
    CP::PurgeDirectory($targethelpfolder, 1);
    my $unzipcmd = $self->perlinstallroot   . qq(/vendor/lib/auto/share/dist/Citrus/bin/citrusinfl -o $helpsource -d $targethelpfolder);
    system($unzipcmd) and die 'Failed to run zip command : ' . $!;
}

sub get_module_installer {
    my ($self) = @_;
    require CM::Build::Modules;
    
    my $shareconfigdir = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/config';
    my $vendorfilepath = qq($shareconfigdir/configvendor.pm);
    my $privfilepath   = qq($shareconfigdir/configprivlib.pm);
    my $sitefilepath   = qq($shareconfigdir/configsitelib.pm);
    my $packfilepath   = qq($shareconfigdir/configpacklib.pm);
    my $mingroot = ( CP::IsWindows() ) ? $self->installroot . '/' . $self->mingwbuilder->headname : '';
    my $inst = CM::Build::Modules->new(
        vendorconfig => $vendorfilepath,
        privconfig   => $privfilepath,
        siteconfig   => $sitefilepath,
        trunkroot    => $self->trunkroot,
        wxwidgets    => $self->wxwidgets, # doesn't matter here
        perlroot     => $self->perlinstallroot,
        packconfig   => $packfilepath,
        architecture => $self->architecture,
        citrusos     => $self->citrusos,
        installroot  => $self->installroot,
        mingwroot    => $mingroot,
        flavour      => $self->flavour,
    );
    return $inst;
}

sub get_package_installer {
    my ($self, $wxwidgets) = @_;
    require CM::Build::Modules;
    
    my $shareconfigdir = $self->perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/config';
    my $vendorfilepath = qq($shareconfigdir/configpacklib.pm);
    my $privfilepath   = qq($shareconfigdir/configpacklib.pm);
    my $sitefilepath   = qq($shareconfigdir/configpacklib.pm);
    my $packfilepath   = qq($shareconfigdir/configpacklib.pm);
    my $mingroot = ( CP::IsWindows() ) ? $self->installroot . '/' . $self->mingwbuilder->headname : '';
    my $inst = CM::Build::Modules->new(
        vendorconfig => $vendorfilepath,
        privconfig   => $privfilepath,
        siteconfig   => $sitefilepath,
        trunkroot    => $self->trunkroot,
        wxwidgets    => $wxwidgets,
        perlroot     => $self->perlinstallroot,
        packconfig   => $packfilepath,
        architecture => $self->architecture,
        citrusos     => $self->citrusos,
        installroot  => $self->installroot,
        mingwroot    => $mingroot,
        flavour      => $self->flavour,
    );
    
    foreach my $mname ( sort keys %{ $inst->modules } ) {
        $inst->modules->{$mname}->{config} = 'package';
    }

    return $inst;
}

sub build_package_module {
    my($self, $module, $wxwidgets) = @_;
    my $inst = $self->get_package_installer($wxwidgets);
    $inst->install_module($module);
}

sub install_allperl_modules {
    my $self = shift;
    my $inst = $self->get_module_installer;
    $inst->install_all_perl;
}

sub install_wx_modules {
    my ($self) = @_;
    my $inst = $self->get_module_installer;
    $inst->install_wx;
}

sub install_wx_modules_noalien {
    my ($self) = @_;
    my $inst = $self->get_module_installer;
    $inst->install_wx_noalien;
}

sub install_modules {
    my ($self, @modules) = @_;
    my $inst = $self->get_module_installer;
    $inst->install_module($_) for ( @modules );
}

sub create_package {
    my ($self, $package) = @_;
    my $packageclass = 'Citrus::VendorPack::' . $package;
    $packageclass->require or die qq(Could Not Require $packageclass : $@);
    my $vpack = $packageclass->new;
    return if !$vpack->can_build;
    {
        local $ENV{EU_INSTALL_ALWAYS_COPY} = 1;
        $vpack->build_package_content($self);
    }
    return if $vpack->running_test;
    $vpack->create_package;
    my $targettop = $self->perlinstallroot . '/package';
    CP::PurgeDirectory($targettop) if -d $targettop;
}

sub install_package {
    my ($self, $package) = @_;
    my $packageclass = 'Citrus::VendorPack::' . $package;
    $packageclass->require or die qq(Could Not Require $packageclass);
    my $vpack = $packageclass->new;
    $vpack->install_package( $self->perlinstallroot . '/packagedist', $vpack->get_packager_version );
}

sub remove_package {
    my ($self, $package) = @_;
    my $packageclass = 'Citrus::VendorPack::' . $package;
    $packageclass->require or die qq(Could Not Require $packageclass);
    my $vpack = $packageclass->new;
    $vpack->remove_package;
}

#sub relocate_binaries {
#    my $self = shift;
#    return if ($^O !~ /^darwin/i );
#    
#    # Relocate perl executables and libperl so that installer can run
#    
#    my $perlroot = $self->perlinstallroot;
#    
#    my @libperldeps = qw(
#        bin/perl
#    );
#    
#    my $perlvername = 'bin/perl' . $self->perlversion;
#    push( @libperldeps, $perlvername );
#    
#    {
#        my $libperlfrom = join('/', ($perlroot, 'lib/CORE/libperl.dylib'));
#        my $libperlto = '@executable_path/../lib/CORE/libperl.dylib';
#        
#        for my $perldep ( @libperldeps ) {
#            my $targetfile = join('/', ($perlroot, $perldep ));
#            my $keepperms = (stat $targetfile)[2];
#            chmod(0700, $targetfile);
#            my $updatedepencycommand = qq(install_name_tool -change \"$libperlfrom\" \"$libperlto\" \"$targetfile\");
#            qx($updatedepencycommand);
#            chmod($keepperms, $targetfile);
#            print qq(Updated libperl dependency in $perldep\n);
#        }
#    }
#    
#    # Update libperl ID
#    
#    {
#        my $targetfile = join('/', ($perlroot, 'lib/CORE/libperl.dylib' ));
#        my $keepperms = (stat $targetfile)[2];
#        chmod(0700, $targetfile);
#        
#        my $newlibid = '@executable_path/../lib/CORE/libperl.dylib';
#        my $updateidcommand = 'install_name_tool -id ' . $newlibid . ' "' . $targetfile . '"';
#        qx($updateidcommand);
#        chmod($keepperms, $targetfile);
#        print qq(Updated libperl.dylib id to $newlibid\n);
#    }
#    
#}

#sub repair_mac_binaries {
#    my $self = shift;
#    return if ($^O !~ /^darwin/i );
#    print qq(We don't mess with Perl binaries on Mac anymore\n);
#    die 'obsolete proc called';
#    # fix perl executables and libperl that we should not have munged in the first place
#    
#    my $perlroot = $self->perlinstallroot;
#    
#    my @libperldeps = qw(
#        bin/perl
#    );
#    
#    my $perlvername = 'bin/perl' . $self->perlversion;
#    push( @libperldeps, $perlvername );
#    
#    {
#        #my $libperlfrom = join('/', ($perlroot, 'lib/CORE/libperl.dylib'));
#        #my $libperlto = '@executable_path/../lib/CORE/libperl.dylib';
#        
#        my $libperlto = join('/', ($perlroot, 'lib/CORE/libperl.dylib'));
#        my $libperlfrom = '@executable_path/../lib/CORE/libperl.dylib';
#        
#        for my $perldep ( @libperldeps ) {
#            my $targetfile = join('/', ($perlroot, $perldep ));
#            my $keepperms = (stat $targetfile)[2];
#            chmod(0700, $targetfile);
#            my $updatedepencycommand = qq(install_name_tool -change \"$libperlfrom\" \"$libperlto\" \"$targetfile\");
#            qx($updatedepencycommand);
#            chmod($keepperms, $targetfile);
#            print qq(Updated libperl dependency in $perldep\n);
#        }
#    }
#    
#    # Update libperl ID
#    
#    {
#        my $targetfile = join('/', ($perlroot, 'lib/CORE/libperl.dylib' ));
#        my $keepperms = (stat $targetfile)[2];
#        chmod(0700, $targetfile);
#        
#        #my $newlibid = '@executable_path/../lib/CORE/libperl.dylib';
#        my $newlibid = join('/', ($perlroot, 'lib/CORE/libperl.dylib'));
#        my $updateidcommand = 'install_name_tool -id ' . $newlibid . ' "' . $targetfile . '"';
#        qx($updateidcommand);
#        chmod($keepperms, $targetfile);
#        print qq(Updated libperl.dylib id to $newlibid\n);
#    }
#    
#}

sub macosx_install_wxwidgets_library {
    my($self, $targetfile, $wxlibheader, $pathmatch ) = @_;
    
    my $keepperms = (stat $targetfile)[2];
    chmod(0700, $targetfile);
    
    my @allpaths = split(/\//, $targetfile);
    my $libname = pop(@allpaths);
    print qq(Updating Framework Dependency Information in $libname\n);
    my $libfixedpart;
    if($libname =~ /^([^\d\.]+)([\d\.]+)dylib$/) {
        $libfixedpart = $1;
    } else {
        print qq(Could not parse libary name $libname. Shared library may fail in distribution\n);
        return;
    }
    #---------------------------------------------------
    # UPDATE THE LIBRARY ID
    # --------------------------------------------------
    my $idcommand = 'otool -DX "' . $targetfile . '"| grep -e ' . qq('$pathmatch') . ' | cut -d " " -f 1';
    
    my @outputlines = qx($idcommand);
    unless( scalar @outputlines) {
        print qq(Could not parse libary ID for $libname. Shared library may fail in distribution.\n);
        return;
    }
    
    my $truelibraryname;
    my $oldlibraryname;
    my %seenlines = ();
    for my $oline ( @outputlines ) {
        chomp($oline);
        next if(exists($seenlines{$oline}));
        $seenlines{$oline} = 1;
        if($oline =~ /^(.+)\Q$libfixedpart\E([\d\.]+dylib)$/) {
            $truelibraryname = $libfixedpart . $2;
            $oldlibraryname = $oline;
            last;
        }
    }
    if(!$truelibraryname) {
        print qq(Could not parse real libary name for $libname. Shared library may fail in distribution.\n);
        return;
    }
    print qq(Library File $libname is Library ID $truelibraryname\n);
    my $installlibraryid = $wxlibheader . '/' . $truelibraryname;
    
    my $updateidcommand = 'install_name_tool -id ' . $installlibraryid . ' "' . $targetfile . '"';
    qx($updateidcommand);
    {
        @outputlines = qx($idcommand);
        unless( scalar @outputlines) {
            print qq(Could not confirm id update for $libname. Shared library may fail in distribution\n);
            return;
        }
        my $success = 0;
        for my $oline ( @outputlines ) {
            chomp $oline;
            if($oline eq $installlibraryid) {
                print qq(Updated Library ID in $libname\n);
                $success = 1;
                last;
            }
        }
        if(!$success) {
            print qq(Could not confirm id update for $libname after id update. Shared library may fail in distribution\n);
            return;
        }
    }
    
    #---------------------------------------------------
    # UPDATE THE FRAMEWORK DEPENDENCIES
    # --------------------------------------------------
    
    $self->macosx_install_wxwidgets_dependency($targetfile, $wxlibheader, $installlibraryid, $pathmatch);
    
    chmod($keepperms, $targetfile);

}

sub macosx_install_wxwidgets_dependency {
    my($self, $targetfile, $wxlibheader, $installlibraryid, $pathmatch ) = @_;
    $installlibraryid ||= 'nolibraryidpassedin';
    my @allpaths = split(/\//, $targetfile);
    my $libname = pop(@allpaths);
        
    #---------------------------------------------------
    # UPDATE THE FRAMEWORK DEPENDENCIES
    # --------------------------------------------------
    my $libidcommand = 'otool -LX "' . $targetfile . '"| grep -e ' . qq('$pathmatch') . ' | cut -d " " -f 1';
    {
        my @outputlines = qx($libidcommand);
        my %seenlines = ();
        for my $oline (@outputlines) {
            chomp($oline);
            next if(exists($seenlines{$oline}));
            $seenlines{$oline} = 1;
            next if $oline =~ /\Q$installlibraryid\E/;
            $oline =~ s/^\s+//;
            $oline =~ s/\s+$//;
            my $originaldependencypath = $oline;
            my @libpaths = split(/\//, $originaldependencypath);
            my $depfilename = $libpaths[-1];
            next if $depfilename !~ /^libwx_/;
            my $newdependencypath = $wxlibheader . '/' . $depfilename;
            my $updatedepencycommand = qq(install_name_tool -change \"$originaldependencypath\" \"$newdependencypath\" \"$targetfile\");
            qx($updatedepencycommand);
            my $success = 0;
            my @checklines = qx($libidcommand);
            for my $checkline (@checklines) {
                chomp($checkline);
                if($checkline =~ /\Q$newdependencypath\E/) {
                    $success = 1;
                    last;
                }
            }
            if($success) {
                print qq(Updated wxWidgets dependencies for $depfilename in $libname.\n);
            } else {
                print qq(Could not confirm dependency update for $depfilename in $libname. Shared library may fail in distribution\n);
            }
            
        }
    }
}

sub macosx_install_wx_bundle {
    my ($self, $bundlename, $targetfile, $wxlibheader, $pathmatch)  = @_;
   
    print qq(Updating framework dependencies for $bundlename\n);
    my $keepperms = (stat $targetfile)[2];
    chmod(0700, $targetfile);
    
    my $libidcommand = 'otool -LX "' . $targetfile . '"| grep -e ' . qq('$pathmatch') . ' | cut -d " " -f 1';
    {
        my @outputlines = qx($libidcommand);
        my %seenlines = ();
        for my $oline (@outputlines) {
            chomp($oline);
            next if(exists($seenlines{$oline}));
            $seenlines{$oline} = 1;
            $oline =~ s/^\s+//;
            $oline =~ s/\s+$//;
            my $originaldependencypath = $oline;
            my @libpaths = split(/\//, $originaldependencypath);
            my $depfilename = $libpaths[-1];
            next if $depfilename !~ /^libwx_/;
            my $newdependencypath = $wxlibheader . '/' . $depfilename;
            my $updatedepencycommand = qq(install_name_tool -change \"$originaldependencypath\" \"$newdependencypath\" \"$targetfile\");
            qx($updatedepencycommand);
            my $success = 0;
            my @checklines = qx($libidcommand);
            for my $checkline (@checklines) {
                chomp($checkline);
                if($checkline =~ /\Q$newdependencypath\E/) {
                    $success = 1;
                    last;
                }
            }
            if($success) {
                print qq(Updated dependency location for $depfilename in $bundlename\n);
            } else {
                print qq(Could not confirm updated dependency location for $depfilename in $bundlename\n);
            }
        }
    }
    
    # update bundle ID not necessary
    if(0){
        
        my $newbundleid = '@executable_path/../vendor/lib/auto/' . $bundlename;
        my $updateidcommand = 'install_name_tool -id ' . $newbundleid . ' "' . $targetfile . '"';
        qx($updateidcommand);
        print qq(Updated Bundle ID for $bundlename\n);
        
    }
    
    chmod($keepperms, $targetfile);
}

#sub install_clean_winsymbols {
#    my $self = shift;
#    return if !CP::IsWindows();
#    my $basedir = $self->perlinstallroot;
#    
#    my @files = CP::SlurpDirectory($basedir, sub {
#        my( $filename, $dirpath ) = @_;
#        my $checkfile = qq($dirpath/$filename);
#        return 1 if -d $checkfile;
#        
#        return ( $checkfile =~ /\.(pdb|dll\.[A-Z]{3})$/);
#    }   );
#    
#    my $filecount = scalar @files;
#    
#    if($filecount) {
#        for my $filepart ( @files ) {
#            print qq( SYMBOL FILE : $filepart REMOVED\n);
#            my $rempath = qq($basedir/$filepart);
#            unlink($rempath);
#        }
#        print qq($filecount symbol files removed\n);
#    } else {
#        print qq(no symbol files found\n);
#    }
#    
#}

sub install_licences {
    my $self = shift;
    my $targetdir = $self->perlinstallroot . '/licenses';
    my $sourcedir = $self->trunkroot . '/licenses';
    File::Copy::Recursive::dircopy( $sourcedir, $targetdir );
}

sub create_local_repository {
    my $self = shift;
    require Citrus::VendorPack;
    my $vpack = Citrus::VendorPack->new;
    $vpack->create_local_repository;
}

sub check_windows_msys {
    my $self = shift;
    if( CP::IsWindows() && !CP::IsMSYS() ) {
        return 0;
    } else {
        return 1;
    }
}

sub require_windows_msys {
    my $self = shift;
    unless($self->check_windows_msys) {
        die 'YOU MUST RUN THIS SCRIPT IN MSYS2 ENVIRONMENT ON WINDOWS';
    }
    return 1;
}

sub check_windows_native {
    if( CP::IsWindows() && CP::IsMSYS() ) {
        return 0;
    } else {
        return 1;
    }
}

sub require_windows_native {
    my $self = shift;
    unless($self->check_windows_native) {
        die 'YOU MUST RUN THIS SCRIPT IN NATIVE ENVIRONMENT ON WINDOWS. MSYS NOT SUPPORTED';
    }
    return 1;
} 



1;
