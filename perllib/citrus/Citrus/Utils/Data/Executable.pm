#########################################################################################
# Package       Citrus::Utils::Data::Executable
# Description:  Create Executable Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: Executable.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Data::Executable;

#########################################################################################

use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator::Data );
use CP::Language;
use Citrus::Constant qw( :citrusexec );
use Citrus::Utils::Executable;

our @items = qw(
    flags 
    requireadmin
    appname 
    appdescription
    productname
    filedescription
    fileversion
    companyname
    copyright
    comments
    trademarks
    iconfile
    macosapp
    forceoverwrite
    execname
    scriptpath
    exectype
    binexec
    
    execgui
    execclearenv
    execallowperlargs
    execasany
    
);

sub new {
    my ($class, $readonly) = @_;
    $readonly ||= 0;
    my $self = $class->SUPER::new( @items );
    return $self;
}

sub read_data {
    my $self = shift;
    CP::LogDebug('Reading Create Executable Detail');
    
    my $config = $self->get_default_config;
    for my $type( @items ) {
        $self->set_value($type, $config->{$type});
    }
    # force write
    $self->set_dirty(1);
    return 1;
}

sub write_data {
    my $self = shift;
    CP::LogDebug('Writing Create Executable Detail');
    
    my %params;
    for my $type( @items ) {
        $params{$type} = $self->get_value($type);
    }

    $params{appdescription} = $params{appname};
    my $flags = 0;
    if( $params{execgui} ) {
        $flags |= CITRUS_APP_GUI;
    } else {
        $flags |= CITRUS_APP_CONSOLE;
    }
    if( $params{execclearenv} ) {
        $flags |= CITRUS_APP_CLEARENVIRONMENT;
    }
    if( $params{execallowperlargs} ) {
        $flags |= CITRUS_APP_ALLOWPERLARGS;
    }
    if( $params{execasany} ) {
        $params{exectype} = 'any';
        $flags |= CITRUS_APP_NOSITECUSTOMIZE;
    }
    
    $params{flags} = $flags;
    
    for my $key ( qw( execgui execclearenv execallowperlargs execasany ) ) {
        delete($params{$key});
    }
    
    my $exec = Citrus::Utils::Executable->new(%params);
    $exec->create_exec;
    
    return 1;
}

sub get_default_config {
    my $self = shift;
    my $defaultconfig = {
        flags           => CITRUS_APP_CONSOLE | CITRUS_APP_CLEARENVIRONMENT,
        requireadmin    => 0,
        appname         => 'My Custom Application',
        appdescription  => 'My Custom Application 1.0.0.0',
        productname     => ' ',
        filedescription => ' ',
        fileversion     => '1.0.0.0',
        companyname     => ' ',
        copyright       => ' ',
        comments        => ' ',
        trademarks      => ' ',
        iconfile        => '',
        macosapp        => 0,
        forceoverwrite  => 0,
        execname        => (CP::IsWindows) ? 'customapp.exe' : 'customapp',
        scriptpath      => '',
        exectype        => 'standard',
        binexec         => 0,
        execgui         => 0,
        execclearenv    => 1,
        execallowperlargs => 0,
        execasany => 0,
    };
    return $defaultconfig;
}

1;
