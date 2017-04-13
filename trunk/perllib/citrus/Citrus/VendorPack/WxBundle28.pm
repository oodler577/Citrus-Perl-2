#########################################################################################
# Package       Citrus::VendorPack::WxBundle28
# Description:  Updates to Wx 2.8.x Additional Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: WxBundle28.pm 123 2012-10-09 08:51:36Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::WxBundle28;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my $currentwidgets = ( Citrus::Flavour() eq 'el3' ) ? '2.8.10' : '2.8.12';
    
    my @modulelist = qw(
        Citrus::WxBundle
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Wx $currentwidgets Stable Release Bundle",
          description => "All Wx packages for the $currentwidgets stable release of wxWidgets",
          conflicts   => [ qw( Wx29 WxWidgets29 WxExtra29 WxBundle29) ],
          requires    => [ qw( Wx28 WxWidgets28 WxExtra28) ],
          wxwidgets   => $currentwidgets,
        }
    );
    return $self;
}

sub can_build {
    my $self = shift;
    return 0 if Citrus::Architecture() =~ /(i64)/;
    return 1;
}

sub build_package_content {
    my ($self, $builder ) = @_;
    
    my $trunkroot = $builder->trunkroot;
    my $perlinstallroot = $builder->perlinstallroot;
    my $perlname = $builder->perlname;
    my $perlversion = $builder->perlversion;
    
    my $targettop = $perlinstallroot . '/package';
    
    my @markexecutable = ();
    
    #-----------------------------------
    # Clean and Create Package Directory
    #-----------------------------------
    
    CP::PurgeDirectory($targettop) if -d $targettop;

    mkdir($targettop, 0755) if !-d $targettop;
    mkdir(qq($targettop/lib), 0755);
    mkdir(qq($targettop/lib/Citrus), 0755);
    my $outputfile = qq($targettop/lib/Citrus/WxBundle.pm);
    open my $fh, '>', $outputfile or die qq(Could not create $outputfile : $!);
    print $fh 'package Citrus::WxBundle;' . qq(\n\n);
    print $fh 'our $VERSION = 0.01;' . qq(\n\n);
    print $fh '1;' . qq(\n);
    close $fh;
    
}

1;
