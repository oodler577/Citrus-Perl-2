#########################################################################################
# Package       Citrus::VendorPack::WxBundle30
# Description:  Updates to Wx 3.0.x Everything Bundle
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::WxBundle30;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my $currentwidgets = '3.0.2';
    
    my @modulelist = qw(
        Citrus::WxBundle
    );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => "Wx $currentwidgets Stable Release Bundle",
          description => "All Wx packages for the $currentwidgets stable release of wxWidgets",
          conflicts   => [ qw( Wx28 WxWidgets28 WxExtra28 WxBundle28) ],
          requires    => [ qw( Wx30 WxWidgets30 WxExtra30) ],
          wxwidgets   => $currentwidgets,
        }
    );
    return $self;
}

sub can_build {
    my $self = shift;
    return 0 if Citrus::Flavour() =~ /(el3|universal)/;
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
