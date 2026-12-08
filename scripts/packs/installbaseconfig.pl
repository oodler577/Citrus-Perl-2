#########################################################################################
# Description:  Make Module Installation
# Created       Tue Jul 26 01:37:21 2011
# svn id        $Id: installbaseconfig.pl 178 2013-04-03 00:34:52Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Modified December 7, 2026 to stage the manifest-listed Windows thread DLL.
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################
BEGIN {
    use lib ( $^O =~ /^mswin/i ) ? 'C:/usr/local/citrusbuild/trunk/perllib/msys' : '/usr/local/citrusbuild/trunk/perllib/msys';
    use lib ( $^O =~ /^mswin/i ) ? 'C:/usr/local/citrusbuild/trunk/perllib/build' : '/usr/local/citrusbuild/trunk/perllib/build';
    use lib ( $^O =~ /^mswin/i ) ? 'C:/usr/local/citrusbuild/trunk/perllib/citrus' : '/usr/local/citrusbuild/trunk/perllib/citrus';
}

use strict;
use warnings;
use File::Copy::Recursive;
use Config;
use File::Slurp;

my $iswindows = ( $^O =~ /^mswin/i );
my $ismac     = ( $^O =~ /^darwin/i );
my $islinux   = ( $^O =~ /^linux/i );

create_config();

sub system_purge_path {
    my($dirpath) = @_;
    if( $iswindows ) {
        $dirpath =~ s/\//\\/g;
        system('rmdir /S /Q "' . $dirpath . '"');
    } elsif( $ismac ) {
        system('rm -rf "' . $dirpath . '"');
    } else {
        system('rm -rf ' . $dirpath);
    }
}

sub create_config {
    my $self = shift;
    
    #my $cptrunk   = ( $iswindows ) ? 'C:/usr/local/trunk' : '/usr/local/CP/trunk';
    
    my $trunkroot = ( $iswindows ) ? 'C:/usr/local/citrusbuild/trunk' : '/usr/local/citrusbuild/trunk';
    my $perlinstallroot = Citrus::RootPath();
    
    my $sharebindir      = $perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/bin';
    my $shareconfigdir   = $perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/config';
    my $sharetemplatedir = $perlinstallroot . '/vendor/lib/auto/share/dist/Citrus/template';
    
    my $perlsourceroot      = $trunkroot . '/templates/citrus/lib';
    my $binsourceroot       = $trunkroot . '/templates/citrus/bin';
    my $perllibsourceroot   = $trunkroot . '/perl';
    # my $citruslibsourceroot = $trunkroot . '/citrusapp';
    my $cpsourceroot        = $trunkroot . '/perllib/cpframework';
    my $citrustarget        = $perlinstallroot . '/citrus';
    my $vendortarget        = $perlinstallroot . '/vendor';
    my $perllibtarget       = $perlinstallroot . '/lib';
    
    system_purge_path(qq($perlinstallroot/vendor));
    system_purge_path(qq($perlinstallroot/lib/Citrus));
    system_purge_path(qq($perlinstallroot/lib/auto/share/dist/Citrus));
    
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
        lib/auto/share
        lib/auto/share/dist
        lib/auto/share/dist/Citrus
    );
    
    if( $iswindows ) {
        push @makelibs, ( qw( apps/CPerlDepExec  apps/CPerlDepExec/site apps/CPerlDepExec/site/lib ) );
    }
    
    for my $mlib ( @makelibs ) {
        my $makepath = $perlinstallroot . qq(/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
    
    # transfer the perl configs
    
    my @copybinfiles;
    
    if($iswindows) {
        @copybinfiles = qw( citrusenv2.bat citrusterm2.bat );
    } elsif( $ismac ) {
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
    
    #my @copyperlconfiglibfiles = qw(
    #    Citrus/Lib.pm  
    #);
    
    #for my $copyperlfile ( @copyperlconfiglibfiles ) {
    #    my $srcfile = qq($perlsourceroot/$copyperlfile);
    #    my $tgtfile = qq($perllibtarget/$copyperlfile);
    #    File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    #}
     
    # All Citrus Files To Citrus lib
    #my @copyperlcitrusfiles = qw (
    #    
    #);
    #
    #{
    #    for my $copyperlfile ( @copyperlcitrusfiles ) {
    #        my $srcfile = qq($perllibsourceroot/$copyperlfile);
    #        my $tgtfile = qq($citrustarget/$copyperlfile);
    #        File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
    #    }
    #}
    
    # Put CP Files in Vendor Lib
    
    my @copycpfiles = qw (
        CP.pm
    );
    
    {
        for my $copyperlfile ( @copycpfiles ) {
            my $srcfile = qq($cpsourceroot/$copyperlfile);
            my $tgtfile = qq($vendortarget/lib/$copyperlfile);
            File::Copy::copy($srcfile, $tgtfile) or die qq(Failed to copy $copyperlfile);
        }
    }
    
    {
        my $sourcedir = qq($cpsourceroot/CP);
        my $targetdir = qq($vendortarget/lib/CP);
        File::Copy::Recursive::dircopy($sourcedir, $targetdir);
    }
    my $perlversion;
    
    my ($perlmajor, $perlminor, $perlrel) = split(/\./, Citrus::PerlVersion() );
    
    
    my $replperlversion = qq($perlmajor.$perlminor) . sprintf("%02d", $perlrel);
    my $replperlversion3 = Citrus::PerlVersion();
    my $replrelease = Citrus::Release();
    my $replheadpath = $perlinstallroot;
    my $replarchitecture = Citrus::Architecture();
    my $repldistname = Citrus::DistName();
    my $repldistlongname = Citrus::DistLongName();
    my $replflavour = Citrus::Flavour();
    my $replsignature = Citrus::Signature();
    my $replmingwversion = Citrus::GCCRelease();
    my $rbuildersystembits = ($Config{ptrsize} == 4) ? '32' : '64';
    
    my $gcclibname = '';
    if( Citrus::GCCRelease() eq 'SEH' ) {
        $gcclibname = 'libgcc_s_seh-1.dll';
    } elsif(Citrus::GCCRelease() eq 'DWARF' ) {
        $gcclibname = 'libgcc_s_dw2-1.dll';
    } else {
        $gcclibname = 'libgcc_s_sjlj-1.dll';
    }
    
    my $perlname = Citrus::PerlVersion();
    $perlname =~ s/\.\d+$//;
    $perlname =~ s/\./-/g;
    
    my $perlidname = Citrus::PerlVersion();
    $perlidname =~ s/\./-/g;
    
    my $replbaseenvname = qq(citrusenv${rbuildersystembits}-${perlname}.bat);
    my $replosxminversion = Citrus::OSXMinVersion();
    my $replosxsdk = Citrus::OSXSDK();
    my $replbuildpath = $replheadpath;
    
    my $mingwbuilderheadname = ($Config{ptrsize} == 4) ? 'mingw32' : 'mingw64';
    
    {
        my $sourcefile = qq($perlsourceroot/Citrus.pm);
        my $outtarget = $perlinstallroot . '/lib/Citrus.pm';
        my $citrusutils = $trunkroot . q(/perllib/citrus/Citrus/Dist/Config.pm);
        require $citrusutils;
        my $wutils = Citrus::Dist::Config->new;
        
        my $fixwidgetcompat = 'C';
        my $citrusversion = qq($perlmajor.$perlminor) . sprintf("%03d", $replrelease);
        my $reploshere = Citrus::CitrusOS();
        my $compatibility = qq(${replflavour}-${reploshere}-${replarchitecture}-${perlmajor}${perlminor}-$fixwidgetcompat);
        my $gcc = 'gcc';
        if( $iswindows ) {
            $gcc = qq($perlinstallroot/$mingwbuilderheadname/bin/gcc.exe);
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
    
    if( $ismac ) {
        my $sourcefile = qq($perlsourceroot/Config_osx.pm);
        my $outtarget = $perlinstallroot . '/vendor/lib/Config_osx.pm';
        unlink($outtarget);
        File::Copy::copy($sourcefile, $outtarget) or die qq(Failed to copy Config_osx : $!);
    }
    
    # create the local site customize
    {
        my $sourcecontent = qq(\nuse Citrus;\n\n1;\n);
        my $outtarget = $perlinstallroot . '/site/lib/sitecustomize.pl';
        if( -e $outtarget) {
            chmod(0644, $outtarget);
        }
        File::Slurp::write_file($outtarget, $sourcecontent);
        chmod(0644, $outtarget);
    }
        
    # install CPAN configs
    
    {
       
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        
        my $configsource = qq(${trunkroot}/templates/citrus/cpan/config-${perlidname}-${osname}-${archname}.pm);
        
        my $creprootforward = $perlinstallroot;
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
        
        my $configfilepath = $perlinstallroot . '/lib/CPAN/Config.pm';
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
        my @varsfilename = ( $iswindows )
            ?  qw( citrusenv2.bat citrusvars.bat ) 
            :  qw( citrusenv2.sh citrusvars.sh ) ;
            
        # CITRUS_BUILD_REPLACE_PERLROOT
        # CITRUS_BUILD_REPLACE_MINGWBIN
        
        my $targetroot = $perlinstallroot;
        my $sourcefile = qq($binsourceroot/$varsfilename[0]);
        my $targetfile = qq($targetroot/bin/$varsfilename[1]);
        my $defaultmingbin = ( $iswindows ) ? qq($perlinstallroot/$mingwbuilderheadname/bin) : '';
        $defaultmingbin =~ s/\//\\/g;
        $targetroot =~ s/\//\\/g if ( $^O =~ /^mswin/i );
        
        my $content =  File::Slurp::read_file( $sourcefile );
        $content =~ s/CITRUS_BUILD_REPLACE_PERLROOT/$targetroot/g;
        $content =~ s/CITRUS_BUILD_REPLACE_MINGWBIN/$defaultmingbin/g  if ( $iswindows );
        if( -f $targetfile ) {
            chmod(0700, $targetfile);
            unlink $targetfile;
        }
        File::Slurp::write_file( $targetfile, $content );
        chmod(0755, $targetfile);
        
        # LIVE ENV
        my $livetitle = 'Citrus BUILD ' . Citrus::PerlVersion() . '.' . Citrus::Release() . ' '
                       . Citrus::Architecture();
        
        if( $iswindows ) {
            my $envliveaddpath = qq($trunkroot/resource/msw/$replarchitecture/tools;$trunkroot/win32/GnuWin32);
            $envliveaddpath =~ s/\//\\/g;
            my $envlivetitle = $livetitle;
            my $envlivetarget = qq($trunkroot/env/) . Citrus::Signature() . '.bat';
            my $envliveworkingdir = $trunkroot . '/scripts';
            my $outcontent = File::Slurp::read_file( qq($binsourceroot/livecitrusterm.bat) );
            unlink($envlivetarget);
            my $citrusenvvarsbat = $perlinstallroot . '/bin/citrusvars.bat';
            $citrusenvvarsbat =~ s/\//\\/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENV/$citrusenvvarsbat/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_ADD_PATH/$envliveaddpath/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_TITLE/$envlivetitle/g;
            $outcontent =~ s/CITRUS_ENV_BUILD_REPLACE_CD/$envliveworkingdir/g;
            File::Slurp::write_file($envlivetarget, $outcontent);
        } else {
            my $envlivetarget = $trunkroot . '/env/' . Citrus::Signature() . '.sh';
            my $outcontent = File::Slurp::read_file( qq($binsourceroot/livecitrusvars.sh) );
            my $varsfile = qq($targetroot/bin/$varsfilename[1]);
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENV/$varsfile/g;
            File::Slurp::write_file($envlivetarget, $outcontent);
        }
        
    }
    
    # install batch wrapped perl commands on Windows
    
    if($iswindows){
       
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        #my $binsource = qq(${trunkroot}/citrusconfig/bin);
        my $bintarget = $perlinstallroot . '/bin';
        my $vendorbintarget = $perlinstallroot . '/vendor/bin';
       
        my $pathtoperl = $perlinstallroot . '/bin/perl';
        $pathtoperl =~ s/\//\\/g;
       
        for my $filename (qw( createimplib.bat createimplibstdcall.bat )) {
            my $srcfile = qq($binsourceroot/$filename);
            my $tgtfile = qq($vendorbintarget/$filename);
            my $outcontent = File::Slurp::read_file( $srcfile );
            $outcontent =~ s/CITRUS_PERL_ROOT/$pathtoperl/g;
            File::Slurp::write_file( $tgtfile, $outcontent );
        }
        
        # put the citrus term in
        {
            my $srcfile = qq($binsourceroot/citrusterm2.bat);
            my $tgtfile = qq($bintarget/citrusterm.bat);
            
            my $nvarfile = qq($bintarget/citrusvars.bat);
            $nvarfile =~ s/\//\\/g;
            my $workdir = $perlinstallroot;
            $workdir =~ s/\//\\/g;
            my $title = 'CitrusPerl ' . Citrus::PerlVersion() . '.' . Citrus::Release() . ' '
                       . Citrus::Architecture();
            
            my $outcontent = File::Slurp::read_file( $srcfile );
            $outcontent =~ s/CITRUS_BUILD_REPLACE_ENVARS/$nvarfile/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_TITLE/$title/g;
            $outcontent =~ s/CITRUS_BUILD_REPLACE_WORKINGDIR/$workdir/g;
            File::Slurp::write_file( $tgtfile, $outcontent );
        }
    }
    
    # install zip unzip usfxstub
    
    {
        my $osname = Citrus::CitrusOS();
        my $archname = Citrus::Architecture();
        
        my $sourceroot = qq($trunkroot/resource/$osname/$archname/tools);
        
        my @sources = qw( citrusdefl citrusinfl usfxstub );
        
        for my $filename ( @sources ) {
            $filename .= '.exe' if $iswindows;
            my $sourcepath = qq($sourceroot/$filename);
            my $targetpath = qq($sharebindir/$filename);
            File::Copy::copy($sourcepath, $targetpath) or die qq(Failed to install $filename : $!);
            chmod(0755, $targetpath);
        }
    }
    
    # create the app dir content
    {
        if( $ismac ) {
            # need to create the specified libperl copies
            my $anystandardtarget = $perlinstallroot . '/citrus/dll/libperl.dylib';
            my $anyapptarget = $perlinstallroot . '/citrus/appdll/libperl.dylib';
            my $sourcelibperl = $perlinstallroot . '/lib/CORE/libperl.dylib';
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
        if( $iswindows ) {
            #my $libgccname = 'libgcc_s_sjlj-1.dll';
            my $libstdcname = 'libstdc++-6.dll';
            my $sourcelibgcc = $perlinstallroot . '/' .  $mingwbuilderheadname . '/bin/' . $gcclibname;
            my $sourcelibstdcpp = $perlinstallroot . '/' .  $mingwbuilderheadname . '/bin/' . $libstdcname;
            my $targetlibgcc = $perlinstallroot . '/apps/CPerlDepExec/' . $gcclibname;
            my $targetlibstdcpp = $perlinstallroot . '/apps/CPerlDepExec/' . $libstdcname;
            my $sourcelibpthread = $perlinstallroot . '/' . $mingwbuilderheadname . '/bin/libwinpthread-1.dll';
            my $targetlibpthread = $perlinstallroot . '/apps/CPerlDepExec/libwinpthread-1.dll';
            my $perlnumber = $perlname;
            $perlnumber =~ s/-//g;
            my $libperl = qq(perl${perlnumber}.dll);
            my $sourcelibperl  = $perlinstallroot . qq(/bin/$libperl);
            my $targetlibperl  = $perlinstallroot . qq(/apps/CPerlDepExec/$libperl);
            my $targetmanifest = $perlinstallroot . qq(/apps/CPerlDepExec/CPerlDepExec.manifest);
            my $sourcemanifest = $trunkroot . '/templates/citrus/bin/CPerlDepExec.manifest';
            
            for my $item ( [ $sourcelibgcc, $targetlibgcc ],
                           [ $sourcelibstdcpp, $targetlibstdcpp ],
                           [ $sourcelibpthread, $targetlibpthread ],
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
            $content =~ s/REPLACEGCCDLL/$gcclibname/g;
            if( -f $targetmanifest ) {
                chmod( 0600, $targetmanifest );
                unlink $targetmanifest;
                die qq(Could not remove $targetmanifest) if -f $targetmanifest;
            }
            File::Slurp::write_file($targetmanifest, $content);
            chmod( 0444, $targetmanifest);
            
            my $customizetarget = $perlinstallroot . '/apps/CPerlDepExec/site/lib/sitecustomize.pl';
            my $customizesource = $trunkroot . '/templates/citrus/lib/sitecustomize.pl';
            my $replcustomroot = $perlinstallroot;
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
    if(Citrus::Flavour() eq 'el3') {
        # distribute the std c++ lib
        my $libfile = 'libstdc++.so.5.0.7';
        my $srclib = $trunkroot . qq(/libsource/linux/x86/el3lib/$libfile);
        my $tgtlib = $perlinstallroot . qq(/lib/CORE/$libfile);
        my $slink = $perlinstallroot . qq(/lib/CORE/libstdc++.so.5);
        
        if( -e $tgtlib ) {
            chmod(0644, $tgtlib);
            unlink $tgtlib;
        }
        File::Copy::copy($srclib, $tgtlib) or die qq(Failed to copy el3 libstdc++ : $!);
        my $mode = (stat($srclib))[2];
        chmod($mode, $tgtlib);
        symlink( $libfile, $slink );
    }

}


1;
