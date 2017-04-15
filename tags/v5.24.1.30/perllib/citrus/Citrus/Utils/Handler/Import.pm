#########################################################################################
# Package       Citrus::Utils::Handler::Import
# Description:  Handle 'Package' Commands
# Created       Sun Apr 01 00:15:05 2012
# SVN Id        $Id: Import.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Handler::Import;

#########################################################################################

use CP::Perl;
use CP::Wx::Download;
use CP::Language;
use CP::Wx::Handler;
use Citrus;
use base qw( CP::Wx::Handler );
use CP::Wx::ProgressTask;
use Wx qw( :id );
use File::Temp;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub remove_sitemodule {
    my $self = shift;
    
    my $busy = Wx::BusyInfo->new(t('Reading Site Library Packlists'));
    CP::TheApp->Yield(1);
    
    my $siteautoroot = Citrus::RootPath() . '/site/lib/auto';

    if(!-d $siteautoroot) {
        CP::LogWarning(t('There are no installed modules in the site library of this Perl'));
        return 1;
    }
    
    my @files = CP::SlurpDirectory($siteautoroot,
        sub {
            my ($filename, $directory) = @_;
            return 1 if -d qq($directory/$filename);
            return 1 if $filename eq '.packlist';
            return 0;
        },

    1 );
    
    $busy = undef;
    
    if(!@files) {
        CP::LogWarning(t('There are no installed modules in the site library of this Perl'));
        return 1;
    }
    
    my @modules;
    
    for my $module( @files ) {
        $module =~ s/[\\\/]\.packlist$//;
        $module =~ s/[\\\/]/::/g;
        push @modules, $module;
    }
    
    my @sortedmodules = sort @modules;
    
    my @choices = Wx::GetMultipleChoices(
        t('Select a module or modules to remove from the site folder of this Perl'),
        t('Remove Module From Site Library'),
        \@sortedmodules, CP::TheApp->GetTopWindow );
    
    if( @choices ) {
        my $msg = t('Are you sure you want to remove the following modules?') . qq(\n\n);
        $msg .= qq($sortedmodules[$_]\n) for ( @choices );
        return if !CP::TheApp->GetTopWindow->WaitForQuestion($msg);
    } else {
        return 0;
    }
    
    
    $busy = Wx::BusyInfo->new(t('Removing Selected Modules'));
    CP::TheApp->Yield(1);
    {
        my $rbrequired = 0;
        
        my @deletenv = qw(
            EU_INSTALL_SITE_SKIPFILE
            PERL_INSTALL_ROOT
            EU_INSTALL_IGNORE_SKIP
            EU_INSTALL_ALWAYS_COPY
            EU_ALWAYS_COPY
        );
        
        delete local @ENV{ @deletenv };
        
        for my $choice ( @choices ) {
            my $modulename = $sortedmodules[$choice];
            my $packlist = qq($siteautoroot/$modulename/.packlist);
            $packlist =~ s/::/\//g;
            
            $ExtUtils::Install::MUST_REBOOT = undef;
            ExtUtils::Install::uninstall( $packlist );
            if(defined($ExtUtils::Install::MUST_REBOOT)
                && $ExtUtils::Install::MUST_REBOOT ) {
                $rbrequired = 1;
            }
        }
        $ExtUtils::Install::MUST_REBOOT = undef;
        # CP::LogWarning(t('Removal of modules requires that you reboot the system.')) if $rbrequired;
    }
    
    CP::LogMessage(t('The selected modules have been removed from site lib.'))
    
}

sub import_sitelib {
    my ( $self, $externalroot ) = @_;
    
    my $pdlg = CP::Wx::ProgressTask->new(
        CP::TheApp->GetTopWindow
    );
    
    $pdlg->AddTask(
        Citrus::Utils::Handler::Import::TaskImport->new({
            externalroot => $externalroot,
        })
    );
    
    my $result = $pdlg->RunTasks;
    $pdlg->Close;
    
    if($result == wxID_CANCEL) {
        CP::LogError(t('Failed to import site library'));
        return 0;
    } else {
        CP::LogMessage(t('Imported site library successfully.'));
        return 1;
    }
}


#########################################################################################

package Citrus::Utils::Handler::Import::TaskImport;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use File::Temp;

__PACKAGE__->create_accessors( qw( externalroot ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    try {
        my $infotext = t('Importing Site Library ');
        $dlg->SetInfoText( $infotext );
        $dlg->Pulse( $infotext );
        CP::TheApp->Yield(1);
        my $utils = Citrus::Dist::Utils->new;        
        my $frompath = $self->externalroot . '/site';
        my $topath   = Citrus::RootPath() . '/site';    
        
        my @symlinks = ();
        my @updatefiles = ();
        {
            my $mapfiles = $utils->map_tree( $self->externalroot, [ 'site' ] );
            for my $file( @$mapfiles ) {
                my $filepath = $self->externalroot . '/' . $file;
                if( -l $filepath ) {
                    my $realfile = readlink( $filepath );
                    if( $realfile =~ /^\// ) {
                        $realfile =~ s/^\Q$frompath\E/$topath/;
                    }
                    my @paths = split(/\//, $file);
                    shift @paths; #drop site
                    my $symfile = pop @paths;
                    my $directory = ( @paths ) ? join('/', ( $topath, @paths )) : $topath;
                    push( @symlinks, [ $directory, $realfile, $symfile ] );
                } else {
                    push( @updatefiles, Citrus::RootPath() . '/' . $file );
                }
            }
        }
        
        # scope local %ENV
        {
        
            my @deletenv = qw(
                EU_INSTALL_SITE_SKIPFILE
                PERL_INSTALL_ROOT
                EU_INSTALL_IGNORE_SKIP
                EU_INSTALL_ALWAYS_COPY
                EU_ALWAYS_COPY
            );
            
            delete local @ENV{ @deletenv };
    
            $ExtUtils::Install::MUST_REBOOT = undef;
            
            my ($plfh, $packlistfile) = File::Temp::tempfile( UNLINK => 0 );
            
            my $results = {};
            { 
                ExtUtils::Install::install(
                    [
                        from_to             => { $frompath => $topath,
                                                 write     => $packlistfile
                                                 },
                        verbose             => 1,
                        dry_run             => 0,
                        uninstall_shadows   => 0,
                        skip                => [ qr/lib[\\\/]sitecustomize\.pl$/ ],
                        always_copy         => 1,
                        result              => $results,
                    ]
                );
            }
            
            unlink($packlistfile) if $packlistfile;
        }
        
        for my $newfile ( @updatefiles ) {
            $utils->replace_path( $newfile, $self->externalroot, Citrus::RootPath() );
        }
        
        if(defined($ExtUtils::Install::MUST_REBOOT)
             && $ExtUtils::Install::MUST_REBOOT ) {
            CP::LogWarning(t('Import of Site Library requires that you reboot the system.'));
        }
        
        $ExtUtils::Install::MUST_REBOOT = undef;
    
        my $returndir = getcwd();
        for my $symlink ( @symlinks ) {
            chdir( $symlink->[0]);
            chmod( 0777, $symlink->[2]);
            unlink($symlink->[2]);
        }
        for my $symlink ( @symlinks ) {
            chdir( $symlink->[0]);
            symlink( $symlink->[1], $symlink->[2] );
        }
        chdir($returndir);
        
    } catch {
        $error = $_;
    };
    
    if( $error ) {
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

1;
