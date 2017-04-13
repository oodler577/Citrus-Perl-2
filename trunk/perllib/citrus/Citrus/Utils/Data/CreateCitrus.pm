#########################################################################################
# Package       Citrus::Utils::Data::CreateCitrus
# Description:  Citrus Distribution Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: CreateCitrus.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Data::CreateCitrus;

#########################################################################################

use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator::Data );
use CP;
use CP::Language;
use Citrus::Dist::Config;

our $VERSION = '0.10';

sub new {
    my ($class, $readonly) = @_;
    $readonly ||= 0; # not used
    my $cfg = Citrus::Dist::Config->new;
    my @items = $cfg->get_config_names();
    push( @items, 'configfilepath', 'splashpath', 'customscriptpath', 'makenewstyle', 'makeoldstyle', 'makenongui' );
    my $self = $class->SUPER::new( @items );
    return $self;
}

sub read_data {
    my $self = shift;
    CP::LogDebug('Reading Distribution Detail');
    my $cfg = Citrus::Dist::Config->new;
    my @items = $cfg->get_config_names();
    my $config = $cfg->get_config;
    for my $type( @items ) {
        $self->set_value($type, $config->{$type});
    }
    # override the defaults
    $self->set_value('DistLongName', 'Custom Perl');
    $self->set_value('DistName', 'CustomPerl');
    $self->set_value('Relocated', 0);
    
    my $configfile = CP::TheApp->get_auto_shareroot . '/temp/Citrus.pm';
    $self->set_value('configfilepath', $configfile);
    
    my $splashpath = RF('image/citrussplash.png');
    $self->set_value('splashpath', $splashpath);
    
    $self->set_value('customscriptpath', '');
    $self->set_value('makenewstyle', 1);
    $self->set_value('makeoldstyle', 0);
    $self->set_value('makenongui', 0);
    
    $self->set_dirty(1);
    return 1;
}

sub write_data {
    my $self = shift;
    CP::LogDebug('Writing Distribution Detail');
    
    my $makenew = $self->get_value('makenewstyle');
    my $makeold = $self->get_value('makeoldstyle');
    
    unless ($makeold || $makenew) {
        croak(t('You must select one or both styles of distribution to create.'));
    }
    
    my $cfg = Citrus::Dist::Config->new;
    
    my $signature = $self->get_value('Signature');
    my $release   = $self->get_value('Release');
    my $suffix    = sprintf("%03d", $release);
    $signature =~ s/\d{3}$/$suffix/;
    $self->set_value('Signature', $signature);
    
    my @items = $cfg->get_config_names();
    my $outconfig = {};
    for my $type( @items ) {
        $outconfig->{$type} = $self->get_value($type);
    }
    my $outfile = $self->get_value('configfilepath');
    if( $outfile ) {
        $cfg->write_config($outconfig, $outfile);
    }
    
    return 1;
}

sub get_citrus_config_data {
    my $self = shift;
    CP::LogDebug('Returning Distribution Config Data');
    my $configout = {};
    for my $type( $self->get_value_types ) {
        $configout->{$type} = $self->get_value($type);
    }
    return $configout;
}

1;
