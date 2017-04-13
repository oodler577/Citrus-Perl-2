#########################################################################################
# Package       Citrus
# Description:  Citrus Perl
# Created       Thu Feb 03 14:42:15 2011
# SVN Id        $Id: Citrus.pm 78 2012-10-05 01:30:04Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus;

##########################################################
#
# Citrus is loaded from sitecustomize.pl on a freshly
# installed Citrus only to check if this Perl has been
# relocated yet.
#
# It is otherwise only used when relocating on install
# or if you want to create your own distribution.
#
# You can include it harmlessly if you want to
# package with Citrus Packager or PAR etc. and query the values
# although most values are useless in a packaged
# Perl script
#
##########################################################

use strict;
#use warnings;
# we want to reload this without sub redefinition warnings

our $VERSION       = 'CITRUS_BUILD_REPLACE_CITRUS_VERSION';

our $CITRUSPACKAGED = (
       $Cava::Packager::PACKAGED
    || $Citrus::Packager::PACKAGED
    || (exists($ENV{PAR_0}) && -f($ENV{PAR_0}))
  ) ? 1 : 0;

my $_installpath_part_a = 'CITRUS_BUILD_REPLACE_HEADPATH_A';
my $_installpath_part_b = 'CITRUS_BUILD_REPLACE_HEADPATH_B';

my $_createpath_part_a = 'CITRUS_BUILD_REPLACE_CREATEPATH_A';
my $_createpath_part_b = 'CITRUS_BUILD_REPLACE_CREATEPATH_B';

my $_buildpath_part_a = 'CITRUS_BUILD_REPLACE_BUILDPATH_A';
my $_buildpath_part_b = 'CITRUS_BUILD_REPLACE_BUILDPATH_B';

sub Version        { 'CITRUS_BUILD_REPLACE_CITRUS_VERSION' }
sub PerlVersion    { 'CITRUS_BUILD_REPLACE_CITRUS_PERLVERSION' }
sub Release        { CITRUS_BUILD_REPLACE_CITRUS_RELEASE  }
sub Flavour        { 'CITRUS_BUILD_REPLACE_CITRUS_FLAVOUR'  }
sub RootPath       { $_installpath_part_a . $_installpath_part_b;  }
sub CreatePath     { $_createpath_part_a . $_createpath_part_b;  }
sub BuildPath     { $_buildpath_part_a . $_buildpath_part_b;  }
sub DistName       { 'CITRUS_BUILD_REPLACE_CITRUS_DISTNAME' }
sub DistLongName   { 'CITRUS_BUILD_REPLACE_CITRUS_DISTLONGNAME' }
sub GCCVersion     { 'CITRUS_BUILD_REPLACE_CITRUS_GCCVERSION' }
sub GCCRelease     { 'CITRUS_BUILD_REPLACE_CITRUS_GCCRELEASE' }
sub Architecture   { 'CITRUS_BUILD_REPLACE_CITRUS_ARCHITECTURE' }
sub CitrusOS       { 'CITRUS_BUILD_REPLACE_CITRUS_CITRUSOS' }
sub Signature      { 'CITRUS_BUILD_REPLACE_CITRUS_SIGNATURE' }
sub OSXMinVersion  { 'CITRUS_BUILD_REPLACE_CITRUS_OSXMINVERSION' }
sub OSXSDK         { 'CITRUS_BUILD_REPLACE_CITRUS_OSXSDK' }
sub Relocated      { CITRUS_BUILD_REPLACE_CITRUS_RELOCATED; }
sub Compatibility  { 'CITRUS_BUILD_REPLACE_CITRUS_COMPATIBILITY' }
sub CitrusFile     { __FILE__; }
sub Packaged       { $CITRUSPACKAGED; }

#CITRUSGUARD

unless( Citrus::Relocated() || $Citrus::Relocation::VERSION ) {
    
    # relocate this perl - Citrus::Relocation::VERSION is set in the relocation script
    
    require Cwd;
    
    my $libroot = Cwd::realpath( $^X );
    
    my $ismacapp = ( ($^O =~ /darwin/ ) && ( $libroot =~ /\.app\/Contents\/MacOS\/[^\/]+$/) ) ? 1 : 0;
    
    $libroot =~ s/[\\\/][^\\\/]+[\\\/][^\\\/]+$//;
    if( $^O =~ /^mswin/i ) {
        $libroot =~ s/\\/\//g;
    }
    if( $ismacapp ) {
        $libroot =~ s/[\\\/][^\\\/]+[\\\/][^\\\/]+[\\\/][^\\\/]+$//;
    }
    
    system(qq($libroot/bin/relocateperl)) and die 'Perl has not been relocated';
    
    # Don't get into a loop here if something odd happened in relocaction
    $Citrus::Relocation::VERSION ||= '0.10';
    delete($INC{'Citrus.pm'});
    require Citrus;
}

# ensure the required paths are present
{
    unless( $CITRUSPACKAGED ) {
        my $privbin = Citrus::RootPath() . '/bin';
        my $vendbin = Citrus::RootPath() . '/vendor/bin';
        my $packbin = Citrus::RootPath() . '/package/bin';
        my $sitebin = Citrus::RootPath() . '/site/bin';
        
        my $path = $ENV{PATH};
        if( $^O =~ /^mswin/i) {
            $privbin =~ s/\//\\/g;
            $path = $privbin . ';' . $path if $path !~ /\Q$privbin\E/i;
            $vendbin =~ s/\//\\/g;
            $path = $vendbin . ';' . $path if $path !~ /\Q$vendbin\E/i;
            $packbin =~ s/\//\\/g;
            $path = $packbin . ';' . $path if $path !~ /\Q$packbin\E/i;
            $sitebin =~ s/\//\\/g;
            $path = $sitebin . ';' . $path if $path !~ /\Q$sitebin\E/i;
        } else {
            $path = $privbin . ':' . $path if $path !~ /\Q$privbin\E/;
            $path = $vendbin . ':' . $path if $path !~ /\Q$vendbin\E/;
            $path = $packbin . ':' . $path if $path !~ /\Q$packbin\E/;
            $path = $sitebin . ':' . $path if $path !~ /\Q$sitebin\E/;
        }
        
        $ENV{PATH} = $path;
    }
}

1;

__END__

