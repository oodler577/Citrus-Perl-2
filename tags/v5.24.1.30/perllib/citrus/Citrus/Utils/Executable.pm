#########################################################################################
# Package       Citrus::Utils::Executable
# Description:  Make Citrus Executables
# Created       Wed Apr 04 18:57:47 2012
# SVN Id        $Id: Executable.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Executable;

#########################################################################################

use CP::Perl;
use CP::Class;
use base qw( CP::Class );
use Citrus::Constant qw( :citrusexec );
use Citrus;
use CP;
use File::Copy;
use File::Slurp;
use Config;
use CP::Language;

__PACKAGE__->create_dual_accessors( qw( flags flagreplacestr pathreplacestr
                                       requireadmin appname appdescription
                                       productname productversion filedescription
                                       fileversion companyname copyright
                                       comments trademarks iconfile macosapp
                                       forceoverwrite execname scriptpath exectype
                                       binexec citruslib rootpath
                                  ) );

sub new {
    my ($class, %params) = @_;
    
    $params{flagreplacestr} = 'CITRUSRUNTIMEFLAGSCITRUSRUNTIMEFLAGS';
    $params{pathreplacestr} = 'CITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPTCITRUSRELATIVESCRIPT';
    $params{appname}         ||= 'Perl Executable';
    $params{productname}     ||= $params{appname};
    $params{filedescription} ||= 'Perl Executable';
    $params{appdescription}  ||= $params{filedescription};
    $params{fileversion}     ||= '1.0.0.0';
    $params{productversion}  ||= $params{fileversion};
    $params{companyname}     ||= ' ';
    $params{copyright}       ||= ' ';
    $params{comments}        ||= ' ';
    $params{trademarks}      ||= ' ';
    $params{exectype}        ||= 'standard';
    $params{rootpath}        ||= Citrus::RootPath();
    if( not exists($params{citruslib}) ) {
        $params{citruslib} = ( $params{exectype} eq 'any'  ) ? 1 : 0;
    }
    
    if( CP::IsWindows && $params{execname} !~ /\.exe$/i ) {
        $params{execname} .= '.exe';
    }
        
    my $self = $class->SUPER::new(\%params);
    
    return $self;
}

sub create_exec {
    my $self = shift;
    if( !$self->forceoverwrite && $self->target_exists ) {
        croak(t('cannot overwrite existing executable without force overwrite'));
    }
    my @validerrors = $self->validate;
    if(@validerrors) {
        my $errors = join("\n", @validerrors);
        croak $errors;
    }
    try {
        
        $self->setup_paths;
        my $targetexec = $self->get_target_execpath;
        if(CP::IsWindows()) {
            # replace the .exe extension during binary updates
            $targetexec =~ s/\.exe$/\.dat/i;
        }
        my $targetscript = $self->get_target_scriptpath;
        my $sourceexec = $self->get_templateexecpath;
        File::Copy::copy($sourceexec, $targetexec) or croak qq(failed to copy $sourceexec to $targetexec : $!);
            
        my $apptypereplace = ( $self->macosapp ) ? 1 : 0;
        my $scriptcontent = ( $self->exectype eq 'any' )
            ? $self->any_prefix_template
            : $self->standard_prefix_template;
        
        my $replcitruslib = ( $self->citruslib ) ? 'require Citrus::Lib;' : '';
        # don't use Citrus Lib at present
        $replcitruslib = '';
        
        $scriptcontent =~ s/CITRUSREPLACEISMACAPP/$apptypereplace/g;
        $scriptcontent =~ s/CITRUSREPLACEREQUIRECITRUSLIB/$replcitruslib/g;
        
        my $sourcecontent = File::Slurp::read_file( $self->scriptpath );
        $scriptcontent .= $sourcecontent;
        
        File::Slurp::write_file( $targetscript, $scriptcontent ) or croak qq(failed to write ) . qq($targetscript : $!);
        
        $self->binupdate($targetexec);
        if(CP::IsWindows()) {
            # restore the .exe extension after binary updates
            my $bintarget = $targetexec;
            $targetexec =~ s/\.dat$/\.exe/i;
            rename $bintarget, $targetexec;
        }
        chmod(0755, $targetexec);
        chmod(0444, $targetscript);
        
    } catch {
        croak($_);
    };
}

sub setup_paths {
    my $self = shift;
    my $scriptpath = $self->get_target_scriptpath();
    my $exepath = $self->get_target_execpath();
    if( -e $scriptpath ) {
        chmod(0664, $scriptpath );
        unlink $scriptpath;
        croak(t('Failed to remove %s', $scriptpath)) if -e $scriptpath;
    }
    if( -e $exepath ) {
        chmod(0664, $exepath );
        unlink $exepath;
        croak(t('Failed to remove %s', $exepath)) if -e $exepath;
    }
    if( $self->macosapp ) {
        
        my @roots = (
            $self->rootpath . '/bin/'  . $self->execname . '.app',
            $self->rootpath . '/apps/' . $self->execname . '.app',
        );
        for my $pathdir ( @roots ) {
            CP::PurgeDirectory($pathdir);
            croak(t('Failed to remove %s', $pathdir)) if -e $pathdir;
        }
        
        my @needappdirs = qw(
            Contents
            Contents/MacOS
            Contents/Resources
            Contents/Frameworks
        );
        my $approot = $self->get_macosapp_rootfolder;
        mkdir( $approot , 0755 );
        mkdir( qq($approot/$_), 0755 ) for ( @needappdirs );
    }
}

sub target_exists {
    my $self = shift;
    my $scriptpath = $self->get_target_scriptpath();
    return 1 if -f $scriptpath;
    my $exepath = $self->get_target_execpath();
    return 1 if -f $exepath;
    return 0;
}

sub get_templateexecpath {
    my $self = shift;
    
    my $templatebin = CP::GetPathInInc('auto/share/dist/Citrus/bin');
    my $texname;
    if( $self->exectype eq 'any' && !CP::IsWindows ) {
        $texname = ( $self->macosapp ) ? 'citrusanyapp' : 'citrusany';
    } else {
        $texname = 'citrusexec';
    }
    $texname .= '.exe' if CP::IsWindows;
    return qq($templatebin/$texname);
}

sub get_target_scriptpath {
    my $self = shift;
    if( $self->macosapp ) {
        return $self->get_macosapp_rootfolder . '/Contents' . $self->get_relative_scriptpath;
    } else {
        return $self->rootpath . $self->get_relative_scriptpath;
    }
}

sub get_macosapp_rootfolder {
    my $self = shift;
    my $subfolder = ( $self->binexec ) ? '/bin/' : '/apps/';
    return $self->rootpath . $subfolder . $self->appname . '.app';
}

sub get_target_execpath {
    my $self = shift;
    my $subfolder = ( $self->binexec ) ? '/bin/' : '/apps/';
    if( $self->macosapp ) {
        return $self->get_macosapp_rootfolder . '/Contents/MacOS/' . $self->execname;
    } else {
        return $self->rootpath . $subfolder . $self->execname;
    }
}

sub get_relative_scriptpath {
    my $self = shift;
    my $scriptname = $self->execname;
    $scriptname =~ s/\.exe$//;
    $scriptname .= '.xpl';
    if( $self->macosapp ) {
        return qq(/Resources/$scriptname);
    } else {
        return qq(/apps/scripts/$scriptname);
    }
}

sub validate {
    my $self = shift;
    my @errors = ();
    my $replpath = $self->get_relative_scriptpath;
    my $replflag = $self->flags;
    my $findpath = $self->pathreplacestr;
    my $findflag = $self->flagreplacestr;
    
    my $pathnulls = length($findpath) - length($replpath);
    my $flagnulls = length($findflag) - length($replflag);
    
    if( $pathnulls < 0 ) {
        push @errors, t('The replacement path %s is too long', $replpath);
    }
    
    if( $flagnulls < 0 ) {
        push @errors, t('The replacement flag value %s is too long', $replflag);
    }
    
    return @errors;
}

sub binupdate {
    my ($self, $targetexec) = @_;
    
    my $replpath = $self->get_relative_scriptpath;
    my $replflag = $self->flags;
    my $findpath = $self->pathreplacestr;
    my $findflag = $self->flagreplacestr;
    
    my $pathnulls = length($findpath) - length($replpath);
    my $flagnulls = length($findflag) - length($replflag);
    
    if( $pathnulls < 0 ) {
        die(t('The replacement path %s is to long', $replpath));
    }
    
    if( $flagnulls < 0 ) {
        die(t('The replacement flag value %s is to long', $replflag));
    }
    
    my $padpath = ( $pathnulls > 0 ) ? qq(\0) x $pathnulls : '';
    my $padflag = ( $flagnulls > 0 ) ? qq(\0) x $flagnulls : '';

    chmod( 0660, $targetexec );
    my $tempfile = qq($targetexec.cinst.bak);
    rename( $targetexec, $tempfile ) or croak qq(could not rename $targetexec : $!);
    
    open my $ifh, '<', $tempfile;
    open my $ofh, '>', $targetexec;
    binmode($ifh);
    binmode($ofh);
    
    while(<$ifh>) {
        my $buffer = $_;
        $buffer =~ s[$findpath][$replpath$padpath]g;
        $buffer =~ s[$findflag][$replflag$padflag]g;
        print $ofh $buffer;
    }
    
    close($ofh);
    close($ifh);
    unlink( $tempfile );
    
    if( CP::IsWindows ) {
        require Win32::Exe;
        my $exe = Win32::Exe->new( $targetexec );
        my $inforef = [
            'ProductName=' . $self->productname,
            'ProductVersion=' . $self->productversion,
            'FileDescription=' . $self->filedescription,
            'FileVersion=' . $self->fileversion,
            'OriginalFilename=' . $self->execname,
            'CompanyName=' . $self->companyname,
            'LegalCopyright=' . $self->copyright,
            'InternalName=' . $self->execname,
            'Comments=' . $self->comments,
            'LegalTrademarks=' . $self->trademarks,
            ];
        
        for my $infoline (@$inforef) {
            CP::LogDebug(t('Setting Version Info : %s', $infoline));
        }
        
        $exe->set_version_info($inforef);
        $exe->set_subsystem_windows if( $self->flags & CITRUS_APP_GUI );
        $exe->set_subsystem_console if( $self->flags & CITRUS_APP_CONSOLE );
        my $manifestname = $self->appname;
        $manifestname =~ s/\s+/\./g;
        my $manifestarch = ( $Config::Config{ptrsize} == 8 ) ? 'amd64' : 'x86';
        my $manifest = $exe->get_manifest();
        $manifest->set_assembly_name( $manifestname );
        $manifest->set_assembly_description( $self->appdescription );
        $manifest->set_assembly_version( $self->fileversion );
        $manifest->set_assembly_architecture( $manifestarch );
        my $mexeclevel = ( $self->requireadmin ) ? 'requireAdministrator' : 'asInvoker';
        my $muiaccess = 'false';
        $manifest->set_execution_level($mexeclevel);
        $manifest->set_uiaccess($muiaccess);
        if( !$self->binexec ) {
            $manifest->add_dependency({
                type     => 'win32',
                name     => 'CPerlDepExec',
                version  => '1.0.0.0',
                language => '*',
                processorArchitecture => $manifestarch,
            });
        }
        $exe->set_manifest($manifest);
        
        if( $self->iconfile && -f $self->iconfile ) {
            $exe->set_single_group_icon( $self->iconfile );
        }
        $exe->write;
    }
    
    if( CP::IsMac && $self->macosapp ) {
        my $macroot = $self->get_macosapp_rootfolder;
        my $infolistfile = qq($macroot/Contents/Info.plist);
        my $infocontent = $self->makeinfolist;
        File::Slurp::write_file($infolistfile, $infocontent);
        chmod(0644, $infolistfile);
        my $packinfofile = qq($macroot/Contents/PkgInfo);
        File::Slurp::write_file($packinfofile, 'APPL????');
        chmod(0644, $packinfofile);
        my $iconfile = qq($macroot/Contents/Resources/appicon.icns);
        File::Copy::copy($self->iconfile, $iconfile);
    }
    
    chmod( 0755, $targetexec);
}

sub makeinfolist {
    my $self = shift;
    my $template = q(<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple Computer//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key>
	<string>REPLACEEXECNAME</string>
	<key>CFBundleGetInfoString</key>
	<string>REPLACEEXECINFOSTRING</string>
	<key>CFBundleIconFile</key>
	<string>appicon.icns</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>REPLACEBUNDLENAME</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>REPLACEVERSIONSTRING</string>
	<key>CFBundleSignature</key>
	<string>????</string>
	<key>CFBundleVersion</key>
	<string>REPLACEVERSION</string>
	<key>CGDisableCoalescedUpdates</key>
	<false/>
</dict>
</plist>);
    my $replexecname      = $self->execname;
    my $replexeinfostring = $self->appdescription;
    my $replbundlename    = $self->appname;
    my $replversionstring = $self->appname . ' ' . $self->fileversion;
    my $replversion       = $self->fileversion;
    $template =~ s/REPLACEEXECNAME/$replexecname/g;
    $template =~ s/REPLACEEXECINFOSTRING/$replexeinfostring/g;
    $template =~ s/REPLACEBUNDLENAME/$replbundlename/g;
    $template =~ s/REPLACEVERSIONSTRING/$replversionstring/g;
    $template =~ s/REPLACEVERSION/$replversion/g;
    return $template;
}

sub any_prefix_template {
    my $self = shift;
    my $template = q(
BEGIN {

# This script needs to be able to run before Perl
# is relocated and without any working initial @INC
    
    package Citrus::Exec; our $PACKAGED = 1;
    
    package main;
    
    my $execpath = $^X;
    my $ismacapp = CITRUSREPLACEISMACAPP;
    
    if($execpath !~ /[\\\\\\/]/) {
        $execpath = './' . $execpath;
    }
    
    $execpath =~ s/[^\\\\\\/]+$//;
    # on MacOSX we may be packaged as an app so our
    # executable is is a different path
    my $libprefix = ( $ismacapp )
        ? '../../../..'
        : '..';
    
    if($^O =~ /^mswin/i ) {
        $execpath =~ s/\\\\/\\//g;
    }
    
    @INC = ( qq($execpath$libprefix/site/lib), qq($execpath$libprefix/vendor/lib), qq($execpath$libprefix/lib) );
    
    require Cwd;
    my $libroot = Cwd::realpath( $^X );
    $libroot =~ s/[\\\\\\/][^\\\\\\/]+[\\\\\\/][^\\\\\\/]+$//;
    if( $^O =~ /^mswin/i ) {
        $libroot =~ s/\\\\/\\//g;
    }
    if( $ismacapp ) {
        $libroot =~ s/[\\\\\\/][^\\\\\\/]+[\\\\\\/][^\\\\\\/]+[\\\\\\/][^\\\\\\/]+$//;
    }
    
    @INC = (
       qq($libroot/site/lib),
       qq($libroot/vendor/lib),
       qq($libroot/lib),
       '.'
    );
    
    my $path = $ENV{PATH};
    
    for my $bin ( qw( bin vendor/bin site/bin ) ) {
        my $binpath = qq($libroot/$bin);
        if( $^O =~ /^mswin/i ) {
            $binpath =~ s/\\//\\\\/g;
            if( $path !~ /\\Q$binpath;\\E/i ) {
                $ENV{PATH} = $binpath . ';' . $path;
            }
        } else {
            if( $path !~ /\\Q$binpath:\\E/ ) {
                $ENV{PATH} = $binpath . ':' . $path;
            }
        }
    }
    
    CITRUSREPLACEREQUIRECITRUSLIB
    
}

);
    return $template;
}

sub standard_prefix_template {
    my $self = shift;
    my $template = q(
BEGIN {
    package Citrus::Exec; our $PACKAGED = 1;
    
    package main;
}

);
    return $template;
}

1;
