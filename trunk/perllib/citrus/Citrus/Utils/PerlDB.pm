#########################################################################################
# Package       Citrus::Utils::PerlDB
# Description:  Citrus Manage Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: PerlDB.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::PerlDB;

#########################################################################################

use CP::Perl;
use CP::Database;
use base qw( CP::Database );
use CP;
use CP::Language;
use Citrus::Utils::PerlDB::DDL;
use CP::Constant qw( :database );

sub new {
    my ($class, $dbtype) = @_;
    # get the standard installation location
    $dbtype ||= CP_DB_TYPE_STANDARD;
    
    # unusually, our resource location is writable;   
    my $datafile = RF('data/perlinfodb.dat');
    
    my $createrequired = ( -f $datafile ) ? 0 : 1;
    
    if($ENV{CITRUS_DEVELOPMENT_FORCE_CREATE_DATABASE}) {
        unlink($datafile);
        $createrequired = 1;
    }
    
    my %params = ( database => $datafile, dbtype => $dbtype  );
    my $self = $class->SUPER::new(\%params);
    
    $self->_create_perl_db if $createrequired;
    
    my $fileddlversion = $self->get_config_value('ddlversion');
        
    if(!$fileddlversion) {
        croak(t('The file %s does not appear to be a Perl Utilities Database File', $datafile));
    }
    if( $fileddlversion > $Citrus::Utils::PerlDB::DDL::UPDATEVERSION ) {
        croak(t(' The Perl Utilities Database has a definition version of %s and cannot be opened by this version ( %s ) of Perl Utilites', $fileddlversion, $Citrus::Utils::PerlDB::DDL::UPDATEVERSION));
    }
    
    if( $fileddlversion < $Citrus::Utils::PerlDB::DDL::UPDATEVERSION ) {
        my $ddl = Citrus::Utils::PerlDB::DDL->new($self);
        $ddl->upgrade( $fileddlversion );
    }
    
    return $self;
}

sub _create_perl_db {
    my $self = shift;
    CP::LogDebug('Creating Utilites Database');
    my $ddl = Citrus::Utils::PerlDB::DDL->new($self);
    $ddl->create;
    CP::LogDebug('Install Values:');
    my $rvals = $self->get_config_values;
    while( my($key, $value) = each %$rvals ) {
        CP::LogDebug('New Default : ' . $key . ' = ' . $value);
    }
}

####################################################################
# METHODS
####################################################################

sub get_config_values {
    my $self = shift;
    my $sql = q(select * from config_values);
    my $result = $self->db_select_arrayref($sql);
    my $rval = {};
    for my $row (@$result) {
        $rval->{$row->[0]} = $row->[1];
    }
    return $rval;
}

sub set_config_value {
    my($self, $name, $value) = @_;
    my $sql = qq(update config_values set config_value = ? where config_name = ?);
    $self->db_execute($sql, $value, $name);
}

sub get_config_value {
    my($self, $name) = @_;
    my $sql = qq(select config_value from config_values where config_name = ?);
    my ($value) = $self->db_selectrow_array($sql, $name);
    return $value;
}

sub get_packages {
    my $self = shift;
    my $sql = q(select package_name, installed_version, available_version, package_file from package);
    my $result = $self->db_select_arrayref($sql);
    my $rval = [];
    for my $row ( @$result ) {
        push @$rval, { package_name      => $row->[0],
                       installed_version => $row->[1],
                       available_version => $row->[2],
                       package_file      => $row->[3],
                     };
    }
    return $rval;
}

sub set_packages {
    my( $self, $packages) = @_;
    my $sql = q(delete from package);
    $self->db_execute($sql);
    $sql = q(insert into package(package_name, installed_version, available_version, package_file )
               values(?,?,?,?));
    for my $row ( @$packages ) {
        $self->db_execute($sql, $row->{package_name}, 
                                $row->{installed_version},
                                $row->{available_version},
                                $row->{package_file},
                          );
    }
}

sub get_package {
    my ($self, $packagename) = @_;
    my $sql = q(select installed_version, available_version, package_file from package where package_name = ?);
    my @row = $self->db_selectrow_array($sql, $packagename);
    return { installed_version => $row[0], available_version => $row[1], package_file => $row[2] };
}

sub set_package {
    my ($self, $packagename, $info) = @_;
    my $sql = q(update package set installed_version = ?, available_version = ?, package_file = ? where package_name = ?);
    $self->db_execute($sql, $info->{installed_version}, $info->{available_version}, $info->{package_file}, $packagename );
}

sub update_installed_package_version {
    my ($self, $packagename, $packageversion) = @_;
    my $sql = q(update package set installed_version = ? where package_name = ?);
    $self->db_execute($sql, $packageversion, $packagename);
}

sub update_available_package_version {
    my ($self, $packagename, $packageversion) = @_;
    my $sql = q(update package set available_version = ? where package_name = ?);
    $self->db_execute($sql, $packageversion, $packagename);
}

sub update_available_package_versions {
    my ($self, $versinfo) = @_;
    my $sql = q(update package set available_version = ? where package_name = ?);
    
    for my $package ( @$versinfo ) {
        $self->db_execute($sql, $package->[1], $package->[0]);
    }
}

sub update_available_package_info {
    my ($self, $packagename, $packageversion, $filename) = @_;
    my $updsql = q(update package set available_version = ?, package_file = ? where package_name = ?);
    my $inssql = q(insert into package ( package_name, installed_version, available_version, package_file)
                     values(?,?,?,?));
    unless($self->db_execute($updsql, $packageversion, $filename, $packagename)) {
        $self->db_execute($inssql, $packagename, 0, $packageversion, $filename);
    }
}

sub update_available_packages_info {
    my ($self, $versinfo) = @_;
    my $updsql = q(update package set available_version = ?, package_file = ? where package_name = ?);
    my $inssql = q(insert into package ( package_name, installed_version, available_version, package_file)
                     values(?,?,?,?));
    
    for my $package ( @$versinfo ) {
        unless( $self->db_execute($updsql, $package->[1], $package->[2], $package->[0]) ) {
            $self->db_execute($inssql, $package->[0], 0, $package->[1], $package->[2]);
        }
    }
}

sub get_installed_packages_from_list {
    my($self, $plist) = @_;
    my $sql = q(select package_name, installed_version from package where installed_version > 0 and package_name = ?);
    my @installed = ();
    for my $pname( @$plist ) {
        my ($packname, $pversion) = $self->db_selectrow_array($sql, $pname);
        push( @installed, { name => $packname, version => $pversion } ) if $pversion;
    }
    return \@installed;
}

sub get_required_packages_from_list {
    my($self, $plist) = @_;
    my $sql = q(select package_name, available_version from package where available_version > installed_version and package_name = ?);
    my @installed = ();
    for my $pname( @$plist ) {
        my ($packname, $pversion) = $self->db_selectrow_array($sql, $pname);
        push( @installed, { name => $packname, version => $pversion } ) if $pversion;
    }
    return \@installed;
}




1;
