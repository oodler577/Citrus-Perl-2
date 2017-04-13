#########################################################################################
# Package       CP::Application::Packager::None
# Description:  App Not Packaged
# Created       Thu Dec 08 10:35:35 2011
# svn id        $Id: None.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Packager::None;

#########################################################################################

package CP::Application::Packager;

use CP::Perl;
use CP::Constant qw( :application );
use Cwd;
use File::Slurp;

our $projroot;
our $appbin;
our $resourcepath;

# we add our libdir to inc if we are plain Perl

sub _config_me {
    my $libconf = CP::GetConfigValue('locallibpath');
    my $resconf = CP::GetConfigValue('localresourcepath');
    my $scriptpath = _get_scriptpath();
    my @pathparts = split(/\//, $scriptpath);
    pop @pathparts; # lose script name
    $appbin = join('/', @pathparts);
    $appbin =~ s/^([^\/])/\/$1/ if !CP_WINDOWS;
    pop @pathparts; # lose 'bin' folder
    
    if( $libconf && $libconf eq 'auto' ) {
        my $autopath = join('/', ( @pathparts, 'lib' ));
        $autopath =~ s/^([^\/])/\/$1/ if !CP_WINDOWS;
        unshift( @INC, $autopath );
    } elsif( $libconf && -d $libconf ) {
        unshift( @INC, $libconf );
    }
    
    if( $resconf && $resconf eq 'auto' ) {
        my $respath = join('/', ( @pathparts, 'res' ));
        $respath =~ s/^([^\/])/\/$1/ if !CP_WINDOWS;
        $resourcepath = ( -d $respath ) ? $respath : $appbin;
    } elsif( $resconf && $resconf =~ /^SEARCHINC(.+)$/) {
        my $addpath = $1;
        $resourcepath = CP::GetPathInInc($addpath);
    } elsif( $resconf && -d $resconf ) {
        $resourcepath = $resconf;
    } else {
        # we need a default
        $resourcepath = $appbin;
    }
    $resourcepath = Cwd::realpath($resourcepath);
    $projroot = join('/', @pathparts);
    $projroot =~ s/^([^\/])/\/$1/ if !CP_WINDOWS;
    $projroot = Cwd::realpath($projroot);
    $appbin = Cwd::realpath($appbin);
}

&_config_me;

sub is_packaged { 0 }

sub get_project_root { $projroot }

sub get_project_bin { qq($projroot/bin) }

sub get_app_bin { $appbin }

sub get_resource_path { $resourcepath; }

sub get_resource_file { get_resource_path() . '/' . $_[0]; }

sub get_resource_content {
    my $file = get_resource_file( $_[0] );
    my $content = '';
    $content = File::Slurp::read_file( $file, { binmode => ':raw' } ) if -f $file;
    return $content;
}

sub _get_scriptpath {
    my $path;
    if(exists($ENV{CP_DEVELOP_SYNTAX_CHECK_SCRIPT})) {
        # running under some syntax checker
        # dummy up script name
        $path = $ENV{CP_DEVELOP_SYNTAX_CHECK_SCRIPT};
    } else {
        $path = Cwd::realpath($0);
    }
    $path = CP::GetPerlPath($path);
    return $path;
}


1;
