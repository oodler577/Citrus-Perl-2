#########################################################################################
# Package       CM::Build::Module::OpenGL
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::OpenGL;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'OpenGL-0.70';
    $params{builder} = 'eumm';
    $params{patches} = [ 'OpenGL-0.70.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    if( CP::IsWindows() ) {
        my $libroot = join( '/', ( $self->trunkroot,  'win32', 'modules',
                                $self->architecture,
                                'freeglut',
                                )
                    );
        
        my @files = qw( freeglut.dll libfreeglut.a );
        my $targetpath = $self->buildpath . '/FreeGLUT';
        
        for my $filename ( @files ) {
            my $target = qq($targetpath/$filename);
            my $source = qq($libroot/$filename);
            unlink($target);
            File::Copy::copy($source, $target) or die qq(Could not copy $filename);
        }
    }
    my $command = ( CP::IsWindows() )
        ? qq(perl Makefile.PL dist=NO_EXCLUSIONS PREFIX=$prefix)
        : qq(perl Makefile.PL PREFIX=$prefix);
    system( $command ) and die qq(Failed to Makefile);
}

sub do_make_test {
    my $self = shift;
    
    # on mac, opengl build works, but tests honk
    return if CP::IsMac();
    
    # we want to shift Windows GLUT DLL to our BLIB
    if( CP::IsWindows() ) {
        my $vendorsource = $self->perlroot . '/vendor/bin/freeglut.dll';
        my $sitesource = $self->perlroot  . '/site/bin/freeglut.dll';
        my $privsource = $self->perlroot  . '/bin/freeglut.dll';
        my $installsource = $self->installprefix  . '/bin/freeglut.dll';
        my $target = $self->buildpath . '/blib/arch/auto/OpenGL/freeglut.dll';
        my $dllbuilt = 0;
        if( -f $vendorsource ) {
            File::Copy::copy( $vendorsource, $target ) or die qq(Could not copy freeglut.dll);
            chmod(0777, $vendorsource);
            unlink($vendorsource);
            $dllbuilt = 1;
        }
        if( -f $sitesource ) {
            unless($dllbuilt) {
                File::Copy::copy( $sitesource, $target ) or die qq(Could not copy freeglut.dll);
            }
            chmod(0777, $sitesource);
            unlink($sitesource);
            $dllbuilt = 1;
        }
        if( -f $privsource ) {
            unless($dllbuilt) {
                File::Copy::copy( $privsource, $target ) or die qq(Could not copy freeglut.dll);
            }
            chmod(0777, $privsource);
            unlink($privsource);
            $dllbuilt = 1;
        }
        if( -f $installsource ) {
            unless($dllbuilt) {
                File::Copy::copy( $installsource, $target ) or die qq(Could not copy freeglut.dll);
            }
            chmod(0777, $installsource);
            unlink($installsource);
            $dllbuilt = 1;
        }
    }
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make test);
    system( $command ) and die qq(Failed to make test);
}


1;
