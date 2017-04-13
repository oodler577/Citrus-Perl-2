#########################################################################################
# Package       Citrus::Utils::PerlDB::DDL
# Description:  Citrus Manage Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: DDL.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::PerlDB::DDL;

#########################################################################################

use CP::Perl;
use CP::Class;
use base qw( CP::Class );
use CP;
use CP::Language;
use Citrus;
use CP::Constant qw( :wxversion );

our $VERSION = '0.10';
our $UPDATEVERSION = 10;

__PACKAGE__->create_both_accessors( qw( perldb ) );

sub new {
    my ($class, $perldb) = @_;
    my $self = $class->SUPER::new(
        { perldb => $perldb }
    );
    return $self;
}

sub create {
    my $self = shift;
    my $pdb = $self->get_perldb;
    $pdb->begin_work;
    for my $sql ( $self->_create_statements ) {
        $pdb->do($sql);
    }
    $pdb->commit;
    $pdb->begin_work;
    for my $sql ( $self->_insert_statements ) {
        $pdb->do($sql);
    }
    $pdb->commit;
}

#----------------------------------------------------
# START UPGRADES
#----------------------------------------------------

sub upgrade {
    my($self, $fileversion) = @_;
    CP::LogMessage(t('Upgrading Perl Utilities database from version %s to version %s', $fileversion, $UPDATEVERSION));    
    # damn you, floating point comparison
    my $compareversion = ($fileversion < 1) ? int( $fileversion * 100 ) : int( $fileversion );
    for (my $i = $compareversion + 1; $i <= $UPDATEVERSION; $i ++) {
        my $upgradeproc = 'upgrade_version_' . $i;
        $self->$upgradeproc;
    }
    CP::LogMessage(t('Perl Utilities database upgraded from version %s to version %s', $fileversion, $UPDATEVERSION));
}

#----------------------------------------------------
# STATEMENTS
#----------------------------------------------------

sub _insert_statements {
    my $self = shift;
    my @sqlstatements = ();
       
    push @sqlstatements, qq(insert into config_values values('ddlversion'  , '$UPDATEVERSION'));
    push @sqlstatements, qq(insert into config_values values('mingwgccpath'  , ''));
    push @sqlstatements, qq(insert into config_values values('catalogdate'  , '1'));
    push @sqlstatements, qq(insert into config_values values('catalogversion'  , '1970-01-01 00:00:00'));
    push @sqlstatements, qq(insert into config_values values('remoteurl'  , ' '));
    
    require Citrus::VendorPack;
    my $vpack = Citrus::VendorPack->new;
    
    my $pkgdetails = $vpack->get_package_details;
    
    for my $pkg ( @$pkgdetails ) {
        # $pkg->{version}
        push @sqlstatements, qq(insert into package values('$pkg->{name}', $pkg->{installed}, 0, '$pkg->{filename}' ));
    }

    return @sqlstatements;
}

sub _create_statements {
    my $self = shift;
    my @sqlstatements = ();
    
    my $sql = q(drop table if exists config_values);
    push @sqlstatements, $sql;
    
    $sql = q(
        create table config_values(
           config_name TEXT PRIMARY KEY NOT NULL,
           config_value TEXT NOT NULL
        )
    );
    push @sqlstatements, $sql;
    
    #----------------------------------
    
    $sql = q(drop table if exists package);
    push @sqlstatements, $sql;
    
    $sql = q(
        create table package(
           package_name TEXT PRIMARY KEY NOT NULL,
           installed_version INTEGER NOT NULL,
           available_version INTEGER NOT NULL,
           package_file TEXT NOT NULL
        )
    );
    push @sqlstatements, $sql;
    
    #----------------------------------
        
    return @sqlstatements;
}

1;
