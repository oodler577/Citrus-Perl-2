#########################################################################################
# Package       Citrus::VendorPack::Exec
# Description:  Updates to Citrus Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Exec.pm 131 2012-10-09 11:39:35Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Exec;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
use Citrus::Constant qw( :citrusexec );
use CP::Language;

sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Citrus::Exec
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Citrus Executable Package',
          description => "Citrus Executables distributed with Citrus Perl",
          installpath => 'privlib',
          can_remove  => 0,
        }
    );
    return $self;
}

sub build_package_content {
    my ($self, $builder) = @_;
    
    my $trunkroot = $builder->trunkroot;
    my $perlinstallroot = $builder->perlinstallroot;
    my $perlname = $builder->perlname;
    my $perlversion = $builder->perlversion;
    
    my $targettop = $perlinstallroot . '/package';
    
    #-----------------------------------
    # Clean and Create Package Directory
    #-----------------------------------
    
    CP::PurgeDirectory($targettop) if -d $targettop;
        
    mkdir($targettop, 0755) if !-d $targettop;
    
    my @makelibs = qw(
        bin
        apps
        apps/scripts
    );
    
    for my $mlib ( @makelibs ) {
        my $makepath =  qq($targettop/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
    
    require Citrus::Utils::Executable;
    my $iconfile = '';
    if( CP::IsWindows ) {
        $iconfile = qq($trunkroot/citrusexec/resource/citrus.ico);
    }
    if( CP::IsMac ) {
        $iconfile = qq($trunkroot/citrusexec/resource/citrus.icns);
    }
    # CITRUS_APP_GUI
    my $cutils = Citrus::Utils::Executable->new(
        flags           => CITRUS_APP_GUI | CITRUS_APP_NOSITECUSTOMIZE | CITRUS_APP_CLEARENVIRONMENT,
        requireadmin    => 0,
        appname         => 'Citrus Perl Utilities',
        appdescription  => 'Citrus Perl Utilities 1.0.0.1',
        productname     => 'Citrus Perl Utilities',
        filedescription => 'Citrus Perl Utilities',
        fileversion     => '1.0.0.1',
        companyname     => ' ',
        copyright       => 'Copyright (c) 2017 Mark Dootson',
        comments        => ' ',
        trademarks      => ' ',
        iconfile        => $iconfile,
        macosapp        => ( CP::IsMac ) ? 1 : 0,
        forceoverwrite  => 1,
        execname        => 'citrusutils',
        scriptpath      => qq($trunkroot/citrusexec/perl/citrusutils.pl),
        exectype        => 'any',
        binexec         => 1,
        citruslib       => 1,
        rootpath        => $targettop,
        
    );
    $cutils->create_exec;
    
    my $relocator = Citrus::Utils::Executable->new(
        flags           => CITRUS_APP_CONSOLE | CITRUS_APP_NOSITECUSTOMIZE | CITRUS_APP_CLEARENVIRONMENT,
        requireadmin    => 0,
        appname         => 'Citrus Perl Relocation',
        appdescription  => 'Citrus Perl Relocation 1.0.0.1',
        productname     => 'Citrus Perl Utilities',
        filedescription => 'Citrus Perl Utilities',
        fileversion     => '1.0.0.1',
        companyname     => ' ',
        copyright       => 'Copyright (c) 2017 Mark Dootson',
        comments        => ' ',
        trademarks      => ' ',
        iconfile        => '',
        macosapp        => 0,
        forceoverwrite  => 1,
        execname        => 'relocateperl',
        scriptpath      => qq($trunkroot/citrusexec/perl/relocateperl.pl),
        exectype        => 'any',
        binexec         => 1,
        citruslib       => 0,
        rootpath        => $targettop,
    );
    $relocator->create_exec;
}

1;
