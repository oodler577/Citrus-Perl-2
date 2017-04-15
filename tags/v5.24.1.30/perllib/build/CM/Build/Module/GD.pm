#########################################################################################
# Package       CM::Build::Module::GD
# Description:  XML::Parser Builder
# Created       Fri Aug 05 15:33:01 2011
# SVN Id        $Id: GD.pm 73 2012-10-03 02:53:37Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::GD;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'GD-2.46';
    $params{builder} = 'eumm';
    $params{patches} = [ 'gd.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $baselibpath = join( '/', ( $self->trunkroot, 'libs',
                       $self->citrusos,
                               $self->architecture ));
    
    my $linklibs;
    my $buildopts = 'FT,PNG,JPEG,UNCLOSEDPOLY,ANIMGIF,FTCIRCLE,VERSION_33';
    if(CP::IsWindows) {
        $linklibs = '-lbgd.dll';
    } elsif(CP::IsMac()) {
        $linklibs = '-lgd-static -lfreetype -lpng -ljpeg -lbz2 -lz';
    } else {
        $buildopts .= ',FONTCONFIG';
        $linklibs = '-lgd-static -lfontconfig -lfreetype -lexpat -lpng -ljpeg -lbz2 -lz';
    }
    
    {
        local $ENV;
        $ENV{CITRUS_GD_ADDINC} = qq(-I$baselibpath/include);
        $ENV{CITRUS_GD_ADDLIBPATH} = qq(-L$baselibpath/lib);
        $ENV{CITRUS_GD_LIBS} = $linklibs;
        
        my $command = qq(perl Makefile.PL --options="$buildopts" --lib_gd_path=$baselibpath --lib_ft_path=$baselibpath --lib_png_path=$baselibpath --lib_jpeg_path=$baselibpath PREFIX=$prefix);
        system( $command ) and die qq(Failed to Makefile);
    }
}

sub do_make_test {
    my $self = shift;
    chdir( $self->buildpath );
    if( CP::IsWindows() ) {
        my $source = join( '/', ( $self->trunkroot, 'libs',
                                $self->citrusos,
                               $self->architecture,
                               'bin', 'libbgd.dll') );
        my $target = $self->buildpath . '/blib/arch/auto/GD/libbgd.dll';
        File::Copy::copy( $source, $target ) or die qq(Could not copy libbgd.dll);
    }
    
    #if( CP::IsMac() ) {
    #    my $source = join( '/', ( $self->trunkroot, 'libs',
    #                           $Citrus::Config::pathconfig->{'citrusos'},
    #                           $Citrus::Config::pathconfig->{'citrusarch'},
    #                           'lib', 'libgd.dylib') );
    #    my $targetpath = $self->perlroot . '/dll';
    #    mkdir($targetpath, 0775) if !-d $targetpath;
    #    my $target = qq($targetpath/libgd.dylib);
    #    File::Copy::copy( $source, $target ) or die qq(Could not copy libgd.dylib);
    #    
    #    # do installname tool on bundle
    #    my $bundlefile = $self->buildpath . '/blib/arch/auto/GD/GD.bundle';
    #    my $replacedylib = '@executable_path/../dll/libgd.dylib';
    #    my $inscommand = qq(install_name_tool -change \"libgd.dylib\" \"$replacedylib\" \"$bundlefile\");
    #    system($inscommand);
    #}
    
    my $command = 'perl -Mlib=blib/lib t/GD.t --write';
    system($command);
    
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    $command = qq($make test);
    system( $command ); # don't  and die qq(Failed to make test);
}

1;
