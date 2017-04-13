#########################################################################################
# Package       Citrus::Utils::Handler::MinGW
# Description:  Handle 'MinGW' Commands
# Created       Sun Apr 01 00:15:05 2012
# SVN Id        $Id: MinGW.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Handler::MinGW;

#########################################################################################

use CP::Perl;
use CP::Wx::Download;
use CP::Language;
use CP::Wx::Handler;
use Storable;
use Citrus;
use base qw( CP::Wx::Handler );
use Config;
use CP::Wx::ProgressTask;
use File::Slurp;
use Wx qw( :id );
use Citrus::Dist::Utils;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub download_gcc {
    my $self = shift;
    my $dl = CP::Wx::Download->new;
    # get the catalog;
    $dl->url('www.citrusperl.com/citrus.catalog');
    my $busy = Wx::BusyCursor->new();
    my $catalogfile = $dl->download;
    if(!$catalogfile) {
        croak(t('Could not download the Citrus Perl Catalog file.'));
        return;
    }
    my $catalog = Storable::lock_retrieve($catalogfile);
    unlink($catalogfile);
    my $compat = Citrus::Compatibility();
    my $mingwurl = (exists($catalog->{mingw}->{$compat})) ? $catalog->{mingw}->{$compat} : undef;
    unless($mingwurl) {
        croak(t('The Citrus Perl catalog contains no compatible GCC for this Perl.'));
        return;
    }
    if( $mingwurl =~ /^(http|ftp):\/\/(.+)$/ ) {
        $dl->protocol($1);
        $dl->url($2);
    } else {
        croak(t('The Citrus Perl catalog does not contain a valid url for a MinGW GCC download.'));
    }
    undef $busy;
    
    #my $mingzip;
    my $mingzip = $dl->download_with_dialog;
    unless($mingzip) {
        croak(t('The application failed to download the requested MinGW GCC distribution.'));
        return;
    }
    # Select a targetpath
    
    my $usemingwroot;
    my $suffix = ( $Config::Config{ptrsize} == 8 ) ? 'mingw64' : 'mingw32';
    my $defaultpath = Citrus::RootPath();
    while( !$usemingwroot ) {
    
        my $targetroot = $self->get_parent->DirectoryDialog(
            prompt    =>  t('Select an empty directory or create a new one for the MinGW installation'),
            context   => 'mingwinstallpath',
            mustexist => 0, # this controls the availability of 'make new folder' option
            defaultpath => $defaultpath,
        );
        unless( $targetroot && -d $targetroot ) {
            my $msg = t('You have not selected an install folder. Do you want to abandon the MinGW install?');
            last if( $self->get_parent->WaitForQuestion($msg) );
            next;
        }
        if( $targetroot =~ /[\\\/](mingw32|mingw64)$/ ) {
            my $msg = t('The MinGW zip contains a top level folder named %s.', $1);
            $msg .= ' ' . t("If you install to this folder you will have a folder path that ends in %s/%s.\n\nIs this what you want?", $1, $1);
            if( $self->get_parent->WaitForQuestion($msg) ) {
                $usemingwroot = $targetroot;
            }
        } else {
            $usemingwroot = $targetroot;
        }
        
        if( $usemingwroot ) {
            if( -e qq($usemingwroot/$suffix)) {
                my $msg = t('The directory %s appears to contain an existing %s folder. You must select or create an empty directory with no %s sub-folder', $usemingwroot, $suffix, $suffix);
                $self->get_parent->WaitForMessage($msg);
                $usemingwroot = undef;
            }
        }
    }
    if(!$usemingwroot) {
        unlink $mingzip if $mingzip && -e $mingzip;
        return;
    }
    
    my $unzip = CP::GetPathInInc('auto/share/dist/Citrus/bin/citrusinfl.exe');
    $mingzip  = CP::GetPerlPath($mingzip);
    
    my $task1 = Citrus::Utils::Handler::MinGW::TaskUnzip->new({
        unzip   => $unzip,
        zipfile => $mingzip,
        target  => $usemingwroot,
        suffix  => $suffix,
    });
    
    my $task2 = Citrus::Utils::Handler::MinGW::TaskVerify->new({
        execpath => qq($usemingwroot/$suffix/bin/gcc),
    });
    
    my $pdlg = CP::Wx::ProgressTask->new(
        $self->get_parent
    );
    $pdlg->AddTask($task1);
    $pdlg->AddTask($task2);
    my $result = $pdlg->RunTasks;
    $pdlg->Close;
    return ( $result == wxID_CANCEL ) ? undef : qq($usemingwroot/$suffix);
}

sub get_gcc_path {
    my $self = shift;
    # Select a targetpath
    
    my $usemingwroot;
    my $suffix = ( $Config::Config{ptrsize} == 8 ) ? 'mingw64' : 'mingw32';
    my $defaultpath = Citrus::RootPath() . '/' . $suffix;
    $defaultpath = '' if !-d $defaultpath;
    while( !$usemingwroot ) {
    
        my $targetroot = $self->get_parent->DirectoryDialog(
            prompt    =>  t('Select the %s directory that contains your MinGW installation', $suffix),
            context   => 'mingwinstallpath',
            mustexist => 1, # this controls the availability of 'make new folder' option
            defaultpath => $defaultpath
        );
        unless( $targetroot && -d $targetroot ) {
            my $msg = t('You have not selected a %s install folder. Do you want to abandon the MinGW install?', $suffix);
            last if( $self->get_parent->WaitForQuestion($msg) );
            next;
        }
        $usemingwroot = $targetroot;
        if( $usemingwroot && $usemingwroot !~ /[\\\/]${suffix}$/ ) {
            my $msg = t('The folder you have selected is not a %s folder. Do you want to abandon the MinGW install?', $suffix);
            $usemingwroot = undef;
            if( $self->get_parent->WaitForQuestion($msg) ) {
                last;
            }
        }
    }
    return undef if !$usemingwroot;
    my $mingwexec = qq($usemingwroot/bin/gcc);
    my $mver = qx($mingwexec -dumpversion);
    chomp $mver;
    if ( $mver !~ /^\d\.\d+\.\d+$/ ) {
        croak('The extracted MinGW does not appear to contain a valid toolset.');
    }
    return qq($usemingwroot);
}

sub set_gcc_path {
    my($self, $gccpath) = @_;
    my $mingwbinpath = $gccpath . '/bin';
    $gccpath = CP::GetSystemPath($gccpath);
    $mingwbinpath = CP::GetSystemPath($mingwbinpath);
    
    my $targetfile = Citrus::RootPath() . '/bin/citrusvars.bat';
    my $template   = Citrus::RootPath() . '/vendor/lib/auto/share/dist/Citrus/template/citrusenv2.bat';
    my $perlroot   = CP::GetSystemPath(Citrus::RootPath());
    my $content = File::Slurp::read_file( $template );
    $content =~ s/CITRUS_BUILD_REPLACE_PERLROOT/$perlroot/g;
    $content =~ s/CITRUS_BUILD_REPLACE_MINGWBIN/$mingwbinpath/g;
    chmod( 0664, $targetfile ) if -e $targetfile;
    File::Slurp::write_file($targetfile, $content);
    chmod( 0444, $targetfile );
    
    # update the libpaths in Config;
    my $oldpath = $Config::Config{libpth};
    $oldpath =~ s/\\/\//g;
    $oldpath =~ s/[\\\/][^\\\/]+[\\\/][^\\\/]+$//;
    my $newpath = $gccpath;
    $newpath =~ s/\\/\//g;
    my $utils = Citrus::Dist::Utils->new;
    for my $file ( qw( /lib/Config.pm /lib/Config_heavy.pl ) ) {
        my $filepath = Citrus::RootPath() . $file;
        $utils->replace_path($filepath, $oldpath, $newpath);
    }
    # and fix our currently loaded Config;
    {
        $newpath =~ s/\//\\/g;
        $oldpath =~ s/\//\\/g;
        my $cobj = tied %Config::Config;
        for my $cv ( qw( libpth incpath lddlflags ldflags ldflags_nolargefiles) ) {
            my $val = $Config::Config{$cv};
            $val =~ s/\Q$oldpath\E/$newpath/g;
            $cobj->{$cv} = $val;
        }
    }
}

#########################################################################################

package Citrus::Utils::Handler::MinGW::TaskUnzip;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );

__PACKAGE__->create_ro_accessors( qw( unzip zipfile target suffix commandcalled ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $dlg = $self->get_progressdialog;
    $dlg->SetInfoText(t('Extracting MinGW Archive'));
    
    my @cmdparams = (
        $self->unzip,
        '-o',
        $self->zipfile,
        '-d',
        $self->target,
    );
    my $pid = $dlg->RunExternalCommand( \@cmdparams );
}

sub end_error {
    my($self, $exitcode) = @_;
    # cleanup
    my $purgdir = $self->target . '/' . $self->suffix;
    $self->get_progressdialog->SetInfoText(t('Purging extract directory'));
    $self->get_progressdialog->SetProgressText(t('Purging extract directory'));
    CP::PurgeDirectory( $purgdir ) if -d $purgdir;
    $self->cleanup;
    $self->get_progressdialog->task_error(t('Failed to extract MinGW to selected directory.'));
}

sub end_success {
    my($self, $exitcode) = @_;
    $self->cleanup;
    $self->get_progressdialog->next_task(t('MinGW was extracted to selected directory.'));
}

sub cleanup {
    my $self = shift;
    unlink $self->zipfile if $self->zipfile && -e $self->zipfile;
}


#########################################################################################

package Citrus::Utils::Handler::MinGW::TaskVerify;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );

__PACKAGE__->create_ro_accessors( qw( execpath ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $dlg = $self->get_progressdialog;
    $dlg->SetInfoText(t('Verifying Extracted MinGW Archive'));
    $dlg->Pulse(t('Verifying Extracted MinGW Archive'));
    my $mingwexec = $self->execpath;
    my $mver = qx($mingwexec -dumpversion);
    chomp $mver;
    if ( $mver !~ /^\d\.\d+\.\d+$/ ) {
        $dlg->task_error(t('The extracted MinGW does not appear to contain a valid toolset.'));
    } else {
        $dlg->next_task;
    }
}


1;
