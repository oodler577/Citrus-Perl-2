#########################################################################################
# Package       Citrus::Utils::Handler::Package
# Description:  Handle 'Package' Commands
# Created       Sun Apr 01 00:15:05 2012
# SVN Id        $Id: Package.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Handler::Package;

#########################################################################################

use CP::Perl;
use CP::Wx::Download;
use CP::Language;
use CP::Wx::Handler;
use Storable;
use Citrus;
use Citrus::Dist::Utils;
use base qw( CP::Wx::Handler );
use CP::Wx::ProgressTask;
use Wx qw( :id );
use Citrus::VendorPack;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub remove_package {
    my ( $self, $packagebase ) = @_;
    
    my $vmaster   = Citrus::VendorPack->new;
    my $package   = $vmaster->get_object_for_packagebase( $packagebase );
    
    my $pdlg = CP::Wx::ProgressTask->new(
        CP::TheApp->GetTopWindow
    );
    
    $pdlg->AddTask(
        Citrus::Utils::Handler::Package::TaskUninstall->new({
            packagebase => $packagebase,
            packagename => $package->packname,
        })
    );
    
    my $result = $pdlg->RunTasks;
    $pdlg->Close;
    
    if($result == wxID_CANCEL) {
        CP::LogError(t('Failed installing package'));
        return 0;
    } else {
        CP::LogMessage(t('Installed package successfully.'));
        return 1;
    }
}

sub install_package {
    my ( $self, $packagebase ) = @_;
    
    # get package conflicts and requires
    my $vmaster   = Citrus::VendorPack->new;
    my $package   = $vmaster->get_object_for_packagebase( $packagebase );
    my $conflicts = $package->get_installed_conflicts;
    my $requires  = $package->get_required_modules;
    
    my $pdlg = CP::Wx::ProgressTask->new(
        CP::TheApp->GetTopWindow
    );
    
    for my $conflict( @$conflicts ) {
        $pdlg->AddTask(
            Citrus::Utils::Handler::Package::TaskUninstall->new({
                packagebase => $conflict->{packbase},
                packagename => $conflict->{packname},
            })
        );
    }
    
    for my $require( @$requires ) {
        $pdlg->AddTask(
            Citrus::Utils::Handler::Package::TaskInstall->new({
                packagebase => $require->{packbase},
                packagename => $require->{packname},
                packageversion => $require->{version},
            })
        );
    }
    
    $pdlg->AddTask(
        Citrus::Utils::Handler::Package::TaskInstall->new({
            packagebase => $packagebase,
            packagename => $package->packname,
            packageversion => $package->get_available_version,
        })
    );
    
    my $result = $pdlg->RunTasks;
    $pdlg->Close;
    
    if($result == wxID_CANCEL) {
        CP::LogError(t('Failed installing package'));
        return 0;
    } else {
        CP::LogMessage(t('Installed package successfully.'));
        return 1;
    }
    
}


#########################################################################################

package Citrus::Utils::Handler::Package::TaskInstall;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Citrus::VendorPack;

__PACKAGE__->create_dual_accessors( qw( packagebase packageversion packagename ) );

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
        my $infotext = t('Installing Package %s', $self->packagename );
        $dlg->SetInfoText( $infotext );
        $dlg->Pulse( $infotext );
        CP::TheApp->Yield(1);
        my $vpack = Citrus::VendorPack->new;
        my $packagepath = $vpack->get_package_filepath($self->packagebase, $self->packageversion);
        if( !-f $packagepath ) {
            $dlg->Pulse( t('Downloading package %s', $self->packagename) );
            CP::TheApp->Yield(1);
            $vpack->cache_local_package($self->packagebase, $self->packageversion);
            $dlg->Pulse( $infotext );
            CP::TheApp->Yield(1);
        }
        my $package = $vpack->get_object_for_packagebase($self->packagebase);
        $package->install_standard_package($self->packageversion);
    } catch {
        $error = $_;
    };
    
    if( $error ) {
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Utils::Handler::Package::TaskUninstall;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Citrus::VendorPack;

__PACKAGE__->create_dual_accessors( qw( packagebase packagename ) );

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
        my $infotext = t('Removing Package %s', $self->packagename );
        $dlg->SetInfoText( $infotext );
        $dlg->Pulse( $infotext );
        CP::TheApp->Yield(1);
        my $vpack = Citrus::VendorPack->new;
        my $package = $vpack->get_object_for_packagebase($self->packagebase);
        $package->uninstall_package();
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
