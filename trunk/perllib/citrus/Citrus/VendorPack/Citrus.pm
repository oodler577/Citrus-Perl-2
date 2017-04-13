#########################################################################################
# Package       Citrus::VendorPack::Citrus
# Description:  Updates to Citrus Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Citrus.pm 176 2013-04-03 00:22:49Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Citrus;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
use Cwd;
use CP::Language;

sub new {
    my $class = shift;
    
    my @modulelist = qw(
        CP
        Citrus::Utils
        Citrus::Dist
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Citrus Package',
          description => "Citrus Perl, CP, CP::Wx and Citrus Applications",
          can_remove  => 0,
          remove_obsolete => 1,
        }
    );
    return $self;
}

sub install_package_fixup {
    my($self, $packagepath, $frompath, $fromrootpath, $topath, $torootpath) = @_;
    
    # we don't want the package config to be amended to vendor as
    # it contains the full relocation path
    
    my $filepath = qq($packagepath/lib/auto/share/dist/Citrus/config/configpacklib.pm);
    print qq(FIXING FILEPATH $filepath\n);
    my $utils = Citrus::Dist::Utils->new;
    my $fixfrom = qq($fromrootpath/CITRUS_REPL_PACKAGE_STRING);
    my $fixto   = qq($torootpath/package);
    $utils->replace_path( $filepath, $fixfrom, $fixto );
    1;
}

sub build_package_content {
    my ($self, $builder ) = @_;
    
    my $trunkroot = $builder->trunkroot;
    my $perlinstallroot = $builder->perlinstallroot;
    my $perlname = $builder->perlname;
    my $perlversion = $builder->perlversion;
    
    my $targettop = $perlinstallroot . '/package';
    
    my @markexecutable = ();
    
    #-----------------------------------
    # Clean and Create Package Directory
    #-----------------------------------
    
    CP::PurgeDirectory($targettop) if -d $targettop;
        
    mkdir($targettop, 0755) if !-d $targettop;
    
    my @makelibs = qw(
        lib
        bin
        lib/Citrus
        lib/CP
        lib/CPAN
        lib/CORE
        lib/auto
        lib/auto/share
        lib/auto/share/dist
        lib/auto/share/dist/Citrus
        lib/auto/share/dist/Citrus/bin
        lib/auto/share/dist/Citrus/config
        lib/auto/share/dist/Citrus/template
        lib/auto/share/dist/Citrus/temp
        lib/auto/share/dist/Citrus/app
        lib/auto/share/dist/Citrus/app/res
        lib/auto/share/dist/Citrus/app/res/data
        lib/auto/share/dist/Citrus/app/res/help
        lib/auto/share/dist/Citrus/app/res/help/en
        lib/auto/share/dist/Citrus/app/res/image
        lib/auto/share/dist/Citrus/app/config
    );
    
    for my $mlib ( @makelibs ) {
        my $makepath =  qq($targettop/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
    
    #---------------------------------
    # Citrus Utils App Resources
    #---------------------------------
    
    my $targetfolder = $perlinstallroot   . '/package/lib/auto/share/dist/Citrus/app/res';
    my $sourcefolder = $trunkroot . '/perllib/citrus/auto/share/dist/Citrus/app/res';
    File::Copy::Recursive::dircopy($sourcefolder, $targetfolder);
    
    # and remove stuff which we only used in dev
    {
        my @dumpresources = qw(
            data/perlinfodb.dat
        );
        
        for my $resource ( @dumpresources ) {
            my $filepath = $perlinstallroot  . '/package/lib/auto/share/dist/Citrus/app/res/' . $resource;
            chmod(0777, $filepath);
            unlink( $filepath );
        }
        
    }
       
    #---------------------------------
    # Citrus Utils App
    #---------------------------------
    
    $targetfolder = $perlinstallroot   . '/package/lib/Citrus';
    $sourcefolder = $trunkroot . '/perllib/citrus/Citrus';
    File::Copy::Recursive::dircopy($sourcefolder, $targetfolder);
    
    #---------------------------------
    # CP 
    #---------------------------------
    
    $targetfolder = $perlinstallroot   . '/package/lib/CP';
    $sourcefolder = $trunkroot . '/perllib/cpframework/CP';
    File::Copy::Recursive::dircopy($sourcefolder, $targetfolder);
        
    my $sourcefile = $trunkroot . '/perllib/cpframework/CP.pm';
    my $targetfile = $perlinstallroot . '/package/lib/CP.pm';
    unlink $targetfile;
    File::Copy::copy($sourcefile, $targetfile);
    
    #---------------------------------
    # Templates
    #---------------------------------
    
    my $sharetemplatedir = $perlinstallroot . '/package/lib/auto/share/dist/Citrus/template';
    my $sharebindir      = $perlinstallroot . '/package/lib/auto/share/dist/Citrus/bin';
    my $shareconfigdir   = $perlinstallroot . '/package/lib/auto/share/dist/Citrus/config';
    
    my @copybinfiles;
    
    if(CP::IsWindows()) {
        @copybinfiles = qw( citrusenv2.bat citrusterm2.bat );
    } elsif(CP::IsMac()) {
        @copybinfiles = qw( citrusenv2.sh );
    } else {
        @copybinfiles = qw( citrusenv2.sh );
    }
    
    for my $copytermfile ( @copybinfiles ) {
        my $srcfile = qq($trunkroot/templates/citrus/bin/$copytermfile);
        my $tgtfile = qq($sharetemplatedir/$copytermfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copytermfile);
        chmod(0755, $tgtfile);
    }
    
    my @copyperlconfigfiles = qw (
        Citrus.pm
    );
    
    for my $copyperlfile ( @copyperlconfigfiles ) {
        my $srcfile = qq($trunkroot/templates/citrus/lib/$copyperlfile);
        my $tgtfile = qq($sharetemplatedir/$copyperlfile);
        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    }
    
    #---------------------------------
    # Extra Configs
    #---------------------------------
    
    if(CP::IsMac()) {
        my $sourcefile = qq($trunkroot/templates/citrus/lib/Config_osx.pm);
        my $outtarget = qq($perlinstallroot/package/lib/Config_osx.pm);
        if( -f $outtarget ) {
            chmod(0777, $outtarget);
            unlink($outtarget);
        }
        
        File::Copy::copy($sourcefile, $outtarget) or die qq(Failed to copy Config_osx : $!);
    }
    
    #--------------------------------
    # install CPAN configs
    #--------------------------------
    
    {
        my $perlver = $perlversion;
        $perlver =~ s/\./-/g;
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        
        my $configsource = qq(${trunkroot}/templates/citrus/cpan/config-${perlver}-${osname}-${archname}.pm);
        
        my $creprootforward = $perlinstallroot;
        my $creprootdoubleback = $creprootforward;
        $creprootdoubleback =~ s/\//\\\\/g;
        
        my $vendorcrepmakeplarg = qq(PREFIX=${creprootforward}/vendor);
        my $vendorcrepbuildplarg = qq(--prefix=${creprootforward}/vendor);
        
        my $privlibcrepmakeplarg = qq(PREFIX=${creprootforward});
        my $privlibcrepbuildplarg = qq(--prefix=${creprootforward});
        
        my $sitelibcrepmakeplarg = qq(PREFIX=${creprootforward}/site);
        my $sitelibcrepbuildplarg = qq(--prefix=${creprootforward}/site);
        
        # different here than in base reconfig - because we need to survive
        # the install process
        
        my $packlibcrepmakeplarg  = qq(PREFIX=${creprootforward}/CITRUS_REPL_PACKAGE_STRING);
        my $packlibcrepbuildplarg = qq(--prefix=${creprootforward}/CITRUS_REPL_PACKAGE_STRING);
        
        my $basecontent = File::Slurp::read_file( $configsource );
        
        $basecontent =~ s/CITRUS_PERLROOT_FORWARD/$creprootforward/g;
        $basecontent =~ s/CITRUS_PERLROOT_DOUBLEBACK/$creprootdoubleback/g;
        
        my $vendorcontent = $basecontent;
        my $privlibcontent = $basecontent;
        my $sitelibcontent = $basecontent;
        my $packlibcontent = $basecontent;
        
        $basecontent =~ s/CITRUS_MAKEPL_ARG//g;
        $basecontent =~ s/CITRUS_BUILDPL_ARG//g;
        $basecontent =~ s/CITRUS_PREREQ_POLICY/follow/g;
        
        $vendorcontent =~ s/CITRUS_MAKEPL_ARG/$vendorcrepmakeplarg/g;
        $vendorcontent =~ s/CITRUS_BUILDPL_ARG/$vendorcrepbuildplarg/g;
        $vendorcontent =~ s/CITRUS_PREREQ_POLICY/follow/g;
        
        $privlibcontent =~ s/CITRUS_MAKEPL_ARG/$privlibcrepmakeplarg/g;
        $privlibcontent =~ s/CITRUS_BUILDPL_ARG/$privlibcrepbuildplarg/g;
        $privlibcontent =~ s/CITRUS_PREREQ_POLICY/follow/g;
        
        $sitelibcontent =~ s/CITRUS_MAKEPL_ARG/$sitelibcrepmakeplarg/g;
        $sitelibcontent =~ s/CITRUS_BUILDPL_ARG/$sitelibcrepbuildplarg/g;
        $sitelibcontent =~ s/CITRUS_PREREQ_POLICY/follow/g;
        
        $packlibcontent =~ s/CITRUS_MAKEPL_ARG/$packlibcrepmakeplarg/g;
        $packlibcontent =~ s/CITRUS_BUILDPL_ARG/$packlibcrepbuildplarg/g;
        $packlibcontent =~ s/CITRUS_PREREQ_POLICY/ask/g;
        
        my $configfilepath  = $perlinstallroot . '/package/lib/CPAN/Config.pm';
        my $vendorfilepath  = qq($shareconfigdir/configvendor.pm);
        my $privlibfilepath = qq($shareconfigdir/configprivlib.pm);
        my $sitelibfilepath = qq($shareconfigdir/configsitelib.pm);
        my $packlibfilepath = qq($shareconfigdir/configpacklib.pm);
        
        File::Slurp::write_file( $configfilepath,  $basecontent );
        File::Slurp::write_file( $vendorfilepath,  $vendorcontent );
        File::Slurp::write_file( $sitelibfilepath, $sitelibcontent );
        File::Slurp::write_file( $privlibfilepath, $privlibcontent );
        File::Slurp::write_file( $packlibfilepath, $packlibcontent );
    }
    
    #------------------------------------------------
    # install batch wrapped perl commands on Windows
    #------------------------------------------------
    
    if(CP::IsWindows()){
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        my $binsource = qq($trunkroot/templates/citrus/bin);
        my $vendorbintarget = qq($perlinstallroot/package/bin);
       
        my $pathtoperl = $perlinstallroot . '/bin/perl';
        $pathtoperl =~ s/\//\\/g;
       
        for my $filename (qw( createimplib.bat createimplibstdcall.bat )) {
            my $srcfile = qq($binsource/$filename);
            my $tgtfile = qq($vendorbintarget/$filename);
            my $outcontent = File::Slurp::read_file( $srcfile );
            $outcontent =~ s/CITRUS_PERL_ROOT/$pathtoperl/g;
            File::Slurp::write_file( $tgtfile, $outcontent );
        }
    }
    
    #-----------------------------------------
    # install zip unzip usfxstub
    #-----------------------------------------
    
    {
        my $perlver = $perlversion;
        $perlver =~ s/\./-/g;
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        
        my $sourceroot = qq($trunkroot/resource/$osname/$archname/tools);
        
        my @sources = qw( citrusdefl citrusinfl usfxstub );
        
        if( CP::IsWindows() ) {
            push @sources, 'citrus7';
        }
        
        for my $filename ( @sources ) {
            $filename .= '.exe' if CP::IsWindows();
            my $sourcepath = qq($sourceroot/$filename);
            my $targetpath = qq($sharebindir/$filename);
            File::Copy::copy($sourcepath, $targetpath) or die qq(Failed to install $filename : $!);
            chmod(0755, $targetpath);
            
            push( @markexecutable, $targetpath );
        }
    }
    
    #-----------------------------------
    # Create the Citrus Executable Stubs
    #-----------------------------------
    
    {
        my $templatetargetdir = $perlinstallroot . '/package/lib/auto/share/dist/Citrus/bin';
        my $templatesourcedir = $trunkroot . '/citrusexec/' . Citrus::CitrusOS() . '/' . Citrus::Architecture();
        my @templatefiles = qw( citrusexec );
        if(!CP::IsWindows) {
            push( @templatefiles, 'citrusany');
        }
        if(CP::IsMac) {
            push( @templatefiles, 'citrusanyapp')
        }
        
        my $builddir = $trunkroot . '/citrusexec';
        
        my $citrusroot = $perlinstallroot;
        
        my $perlnumber = $perlname;
        $perlnumber =~ s/-//g;
        my $libperl = qq(-lperl${perlnumber});
        
        my $buildcommand;
        my $cleancommand;
        my $distcleancommand;
        
        if($^O =~ /^mswin/i ) {
            my $citrusarch = ( Citrus::Architecture() eq 'x86' ) ? 'CITRUSARCH32=1' : 'CITRUSARCH64=1';
            $cleancommand = qq(gmake -f makefile.gcc clean $citrusarch CITRUSROOT=$citrusroot LIBPERL=$libperl);
            $distcleancommand = qq(gmake -f makefile.gcc realclean $citrusarch CITRUSROOT=$citrusroot LIBPERL=$libperl);
            $buildcommand = qq(gmake -f makefile.gcc $citrusarch CITRUSROOT=$citrusroot LIBPERL=$libperl);
        } elsif($^O =~ /^darwin/i ) {
            my $citrusarch = ( Citrus::Architecture() eq 'i32' ) ? 'CITRUSARCHI32=1' : ( Citrus::Architecture() eq 'i64' ) ? 'CITRUSARCHI64=1' : 'CITRUSARCHU32=1';
            $cleancommand = qq(make -f makefile.mac clean $citrusarch CITRUSROOT=$citrusroot);
            $distcleancommand = qq(make -f makefile.mac realclean $citrusarch CITRUSROOT=$citrusroot);
            $buildcommand = qq(make -f makefile.mac $citrusarch CITRUSROOT=$citrusroot);
        } else {
            my $citrusarch = ( Citrus::Architecture() eq 'x86' ) ? 'CITRUSARCH32=1' : 'CITRUSARCH64=1';
            $cleancommand = qq(make -f makefile.linux clean $citrusarch CITRUSROOT=$citrusroot);
            $distcleancommand = qq(make -f makefile.linux realclean $citrusarch CITRUSROOT=$citrusroot);
            $buildcommand = qq(make -f makefile.linux $citrusarch CITRUSROOT=$citrusroot);
        }
        
        chdir($builddir);
        print qq(Working Directory is: ) . cwd() . qq(\n);
        system( $distcleancommand );
        system( $buildcommand ) and die qq(Failed to build citrusreloc);
        system( $cleancommand );
        
        for my $templatefile ( @templatefiles ) {
            $templatefile .= '.exe' if CP::IsWindows;
            unlink qq($templatetargetdir/$templatefile) if -f qq($templatetargetdir/$templatefile);
            File::Copy::copy( qq($templatesourcedir/$templatefile), qq($templatetargetdir/$templatefile) ) or die qq(Failed to copy $templatefile : $!);
        }
        
        if( CP::IsWindows ) {
            my $helperfile = 'cpwinhelper.exe';
            my $targetfile = $perlinstallroot . '/package/bin/' . $helperfile;
            unlink $targetfile if -f $targetfile;
            my $sourcefile = qq($templatesourcedir/$helperfile);
            File::Copy::copy( $sourcefile, $targetfile ) or die qq(Failed to copy $helperfile : $!);
            chmod(0755, $targetfile);
        }
    
    }
    #---------------------------------
    # Cleanout any .svn dirs
    #---------------------------------
    my @svndirs = CP::SlurpDirectory($targettop, sub {
        my($filename, $dir) = @_;
        return -d qq($dir/$filename);
    }, 1, 1);
    for my $dir ( @svndirs ) {
        my $checkpath = qq($targettop/$dir);
        next if !-d $checkpath;
        next if $dir !~ /\.svn$/i;
        CP::PurgeDirectory( $checkpath );
    }
    
    #---------------------------------
    # Set Permissions
    #---------------------------------
    
    my @packagefiles = CP::SlurpDirectory( $targettop );
    
    for my $filename ( @packagefiles ) {
        my $filepath = qq($targettop/$filename);
        chmod(0644, $filepath);
    }
    
    for my $filepath( @markexecutable ) {
        chmod(0755, $filepath);
    }
}

1;
