#########################################################################################
# Package       Citrus::Utils::App
# Description:  Citrus Utils App Module
# Created       Fri Mar 30 14:14:38 2012
# SVN Id        $Id: App.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::App;

#########################################################################################

use CP;
use CP::Perl;
use Citrus;
use Wx qw( :bitmap );
use CP::Application::Wx;
use base qw( CP::Application::Wx );
use Citrus::Utils::ArtProvider qw( :citrusart );
use Citrus::Utils::MainWindow;
use Cwd;
use CP::Language;
use Citrus::Utils::PerlDB; 

sub CITRUS_MODE_INSTALL  { 1 }
sub CITRUS_MODE_STANDARD { 2 }

our $_citrus_run_mode;

sub set_perldb { $_[0]->{_citrus_perldb} = $_[1]; }
sub get_perldb { $_[0]->{_citrus_perldb}; }

sub GetCitrusAppMode {
    return $_citrus_run_mode if defined($_citrus_run_mode);
    $_citrus_run_mode = ( Citrus::Relocated() )
        ? CITRUS_MODE_STANDARD
        : CITRUS_MODE_INSTALL;
    return $_citrus_run_mode;
}

sub OnDelayedStartupEvent {
    my ( $self, $event ) = @_;
    CP::LogFlush;
    my $appname = Citrus::DistLongName();
    if($self->GetCitrusAppMode == CITRUS_MODE_INSTALL ) {
        my $msg = t('%s has not yet been installed correctly. You must install %s before you can continue.', $appname, $appname );
        $msg .= ' ' . t('You may choose to relocate Perl in the current location or install it to a different location.');
        $self->WaitForMessage($msg);
    }
}

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub OnInit {
    my $self = shift;
    $self->SUPER::OnInit( @_ ); # ALWAYS do this first or get unexpected errors
    
    $self->set_perldb( Citrus::Utils::PerlDB->new ) unless Citrus->can('IsPortableRuntime');
    
    #-------------------------------------------------------------
    # Load Standard Icon Bundle
    #-------------------------------------------------------------
    
    {
        my $iconbundle = Wx::IconBundle->new;
        $iconbundle->AddIcon(RF('image/citrus256.png'), wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus128.png'), wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus64.png'),  wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus48.png'),  wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus32.png'),  wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus24.png'),  wxBITMAP_TYPE_PNG);
        $iconbundle->AddIcon(RF('image/citrus16.png'),  wxBITMAP_TYPE_PNG);
        $self->SetIconBundle( $iconbundle );
    }
    
    #-------------------------------------------------------------
    # Set Custom ArtProvider
    #-------------------------------------------------------------
    
    {
        my $artprovider = Citrus::Utils::ArtProvider->new();
        Wx::ArtProvider::PushProvider($artprovider);
    }
    
    #-------------------------------------------------------------
    # Load MainWindow
    #-------------------------------------------------------------
    
    {
        my $topwin = Citrus::Utils::MainWindow->new(
            undef,
            savelayout => 1,
            title      => $self->GetAppName,
        );
        
        $topwin->Show(1);
        $self->SetTopWindow($topwin);
    }
    
    return 1;
}

sub OnExit {
    my $self = shift;
    $self->set_perldb( undef );
    $self->SUPER::OnExit( @_ );
}

sub GetSplashInfo {
    my $self = shift;
    # called during $self->SUPER::OnInit
    if(CP::GetCommandOption('nosplash')) {
        return (undef, undef, undef);
    }
    my $bitmapfile = RF('image/citrussplash.png');
    my $bitmaptype = wxBITMAP_TYPE_PNG;
    my $timeout    = 4000;
    return( $bitmapfile, $bitmaptype, $timeout );
}

# we want to store our app info
# in the lib/auto/share tree
# of this installation.
# NOT the default application dirs

sub GetConfigFilePath {
    my $self = shift;
    if (Citrus->can('IsPortableRuntime')) {
        require Digest::SHA;
        require File::Path;
        require File::Spec;
        my $user = $ENV{LOCALAPPDATA} || $ENV{TEMP};
        my $config = File::Spec->catdir($user, 'Citrus Perl 2', Digest::SHA::sha1_hex(Citrus::RootPath()));
        File::Path::make_path($config);
        return File::Spec->catfile($config, 'wxapp.config');
    }
    return $self->get_auto_shareroot() . '/app/config/wxapp.config';
}

sub get_auto_shareroot {
    my $self = shift;
    return $self->{_cpwx_auto_shareroot} if defined($self->{_cpwx_auto_shareroot});
    $self->{_cpwx_auto_shareroot} = CP::GetPathInInc('auto/share/dist/Citrus');
    return $self->{_cpwx_auto_shareroot};
}

# override CP base mac menubar
sub mac_create_commonmenubar {
    my $self = shift;
    require Citrus::Utils::Menu::File;
    require Citrus::Utils::Menu::Help;
    my $cmenubar = Wx::MenuBar->new();
    my $fmenuname = t('&File');
    my $hmenuname = 'Help'; # Help name string fixed for wxMAC
    $cmenubar->Append(Citrus::Utils::Menu::File->new(undef)->CreateMenu, $fmenuname);
    $cmenubar->Append(Citrus::Utils::Menu::Help->new(undef)->CreateMenu, $hmenuname);
    return $cmenubar;
}

1;
