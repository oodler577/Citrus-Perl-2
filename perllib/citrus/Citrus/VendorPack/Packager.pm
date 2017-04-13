#########################################################################################
# Package       Citrus::VendorPack::Packager
# Description:  Citrus Packager
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Packager;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Citrus::Packager
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Citrus Application Packager ",
          description => "Placeholder for future application packager",
          conflicts   => [ qw( ) ],
          requires    => [ qw( Citrus ) ],
          can_remove  => 0,
        }
    );
    return $self;
}

sub can_build {
    my $self = shift;
    return 1;
}

sub build_package_content {
    my ($self, $builder ) = @_;
    
    my $trunkroot = $builder->trunkroot;
    my $perlinstallroot = $builder->perlinstallroot;
    my $perlname = $builder->perlname;
    my $perlversion = $builder->perlversion;
    
    my $targettop = $perlinstallroot . '/package';
    
    my @markexecutable = (); # add executable items to this
    
    #-----------------------------------
    # Clean and Create Package Directory
    #-----------------------------------
    
    CP::PurgeDirectory($targettop) if -d $targettop;
        
    mkdir($targettop, 0755) if !-d $targettop;
    
    my @makelibs = qw(
        lib
        lib/Citrus
        lib/Citrus/Packager
    );
    
    for my $mlib ( @makelibs ) {
        my $makepath =  qq($targettop/$mlib);
        if(!-d $makepath ) {
            mkdir( $makepath, 0775 );
        }
    }
       
    #---------------------------------
    # Citrus Packager Application
    #---------------------------------
    
    my $targetfolder = $perlinstallroot   . '/package/lib/Citrus';
    my $sourcefolder = $trunkroot . '/packager/perl/lib/Citrus';
    File::Copy::Recursive::dircopy($sourcefolder, $targetfolder);
    
    #my $sourcefile = $trunkroot . '/packager/perl/lib/Citrus/Packager.pm';
    #my $targetfile = $perlinstallroot . '/package/lib/Citrus/Packager.pm';
    #unlink $targetfile;
    #File::Copy::copy($sourcefile, $targetfile);
    
    #---------------------------------
    # Cleanout any .svn dirs
    #---------------------------------
    my @svndirs = CP::SlurpDirectory($targettop, sub {
        my($filename, $dir) = @_;
        return -d qq($dir/$filename);
    }, 1, 1);
    for my $dir ( @svndirs ) {
        my $checkpath = qq($targettop/$dir);
        next if !-d $checkpath;
        next if $dir !~ /\.svn$/i;
        CP::PurgeDirectory( $checkpath );
    }
    
    #---------------------------------
    # Set Permissions
    #---------------------------------
    
    my @packagefiles = CP::SlurpDirectory( $targettop );
    
    for my $filename ( @packagefiles ) {
        my $filepath = qq($targettop/$filename);
        chmod(0644, $filepath);
    }
    
    for my $filepath( @markexecutable ) {
        chmod(0755, $filepath);
    }
    
    return;
}

1;
