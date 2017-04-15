#########################################################################################
# Package       Citrus::Utils::Menu::Tools
# Description:  File Menu
# Created       Fri Mar 30 14:15:46 2012
# SVN Id        $Id: Tools.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Menu::Tools;

#########################################################################################

use CP::Perl;
use Wx qw( wxTheApp :id :bitmap );
use CP::Wx::Menu;
use base qw( CP::Wx::Menu );
use CP;
use CP::Language;
use Citrus;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub CreateMenu {
    my $self = shift;
    my $parent = $self->GetParent;
    my $menu = Wx::Menu->new('');
    
    $self->AddMenuItem($menu, t("&Import Site Folder"), t('Import site library folder from compatible Perl'), \&OnMenuSiteLib,  \&OnMenuUISiteLib );
    $self->AddMenuItem($menu, t('&Remove Site Folder Module'), t('Remove a module installed into Site Library Folder'), \&OnMenuRemove,  \&OnMenuUIRemove );
    
    return $menu;
}

#-----------------------------------------
# COMMANDS
#-----------------------------------------


sub OnMenuSiteLib {
    my ($parent, $event) = @_;
    try {
        my $sitelibroot;
        my ($localmain, $localminor, $localrelease) = split(/\./, Citrus::PerlVersion() );
        my $localarch = Citrus::Architecture();
        my ($extmain, $extminor, $extrelease, $extarch);
        
        if (my $perlpath = $parent->OpenSingleFileDialog(
            prompt    => t('Select a compatible Perl executable to import the site lib from that Perl'),
            context   => 'extperlexecutable',
            filename  => ( CP::IsWindows ) ? 'perl.exe' : 'perl',
            mustexist => 1
        )){
            my $q = ( CP::IsWindows ) ? '"' : "'";
            my $command = $perlpath . q( -MCitrus -e) . $q . q(print Citrus::PerlVersion . qq(.) . Citrus::Architecture . qq(\n);) . $q;
            my $vstr = qx($command);
            chomp($vstr);
            if($vstr =~ /^(\d+)\.(\d+).(\d+)\.(.+)$/) {
                $extmain  = $1;
                $extminor = $2;
                $extrelease = $3;
                $extarch = $4;
            }
            croak(t('The Perl you selected is not Citrus Perl or is not a compatible version of Citrus Perl')) if !$extarch;
            croak(t('The Perl you selected has incompatible architecture %s', $extarch)) if $extarch ne $localarch;
            if( ($extminor ne $localminor)
                || ($extrelease > $localrelease) ) {
                croak(t('The Perl %s you selected is not compatible with this version of Perl', $vstr));
            }
            $command = $perlpath . q( -MCitrus -e) . $q . q(print Citrus::RootPath() . qq(\n);) . $q;
            my $extrootpath = qx($command);
            chomp($extrootpath);
            if( $extrootpath eq Citrus::RootPath() ) {
                croak(t('You appear to have selected the site lib from this Perl to import into itself?'));
            }
            require  Citrus::Utils::Handler::Import;
            my $handler =  Citrus::Utils::Handler::Import->new;
            $handler->import_sitelib($extrootpath);
        }
        
    } catch {
        CP::LogFormatErrors($_, t('The application failed to import the requested site library.'));
    };
}

sub OnMenuUISiteLib {
    my ($parent, $event) = @_;
    
}

sub OnMenuRemove {
    my ($parent, $event) = @_;
    try {
        require Citrus::Utils::Handler::Import;
        my $handler = Citrus::Utils::Handler::Import->new;
        $handler->remove_sitemodule;
    } catch {
        CP::LogFormatErrors($_, t('The application failed to remove the requested module fromsite library.'));
    };
}

sub OnMenuUIRemove {
    my ($parent, $event) = @_;
    
}


1;
