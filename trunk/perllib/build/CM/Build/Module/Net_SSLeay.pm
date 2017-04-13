#########################################################################################
# Package       CM::Build::Module::Net_SSLeay
# Copyright:    Copyright (c) 2011 - 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Net_SSLeay;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use File::Copy;
use Config;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Net-SSLeay-1.81';
    $params{builder} = 'eumm';
    $params{patches} = [ 'Net-SSLeay-1.81.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $openssllib = join( '/', ( $self->trunkroot,  'libs',
                                  $self->citrusos,
                                  $self->architecture
                                )
                    );
    
    my $command = qq(perl Makefile.PL PREFIX=$prefix);
    
    if( ($self->citrusos eq 'linux') &&
        ($self->architecture eq 'x64') ) {
        # $command .= qq( CCFLAGS=\"$Config{ccflags} -Wl,-Bsymbolic\"  LDFLAGS=\"$Config{ldflags} -Wl,-Bsymbolic\" LDDLFLAGS=\"$Config{lddlflags} -Wl,-Bsymbolic\");
        # openssl exe isn't statically linked !!!!!!!
        my $tempstore = qq($openssllib/bin/openssl-temp);
        my $execname  = qq($openssllib/bin/openssl);
        system(qq(mv $execname $tempstore)) and die 'failed to moved openssl exec';
        open(my $fh, '>', $execname) or die qq(failed to open openssl file : $!);
        print $fh '#!/usr/bin/perl' . qq(\n);
        print $fh 'print qq(OpenSSL 1.0.2k  26 Jan 2017\n);' . qq(\n);
        print $fh qq(1;\n);
        close($fh);
        chmod( 0755, $execname);
    }
    
    {
        local $ENV{OPENSSL_PREFIX} = $openssllib;
        system( $command ) and die qq(Failed to Makefile);
    }
    if( ($self->citrusos eq 'linux') &&
            ($self->architecture eq 'x64') ) {
        my $tempstore = qq($openssllib/bin/openssl-temp);
        my $execname  = qq($openssllib/bin/openssl);
        unlink($execname);
        system(qq(mv $tempstore $execname)) and die 'failed to restore openssl exec';
        chmod( 0755, $execname);
        unlink($tempstore);
    }
}

sub do_make {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make static);
    system( $command ) and die qq(Failed to make);
}

sub do_make_test {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make test static);
    system( $command ) and die qq(Failed to make test);
}

sub do_make_install {
    my $self = shift;
    chdir( $self->buildpath );
    my $make = ( CP::IsWindows() ) ? 'dmake' : 'make';
    my $command = qq($make install);
    system( $command ) and die qq(Failed to make install);
    
    # install the openssl binary on windows and linux
    #return if CP::IsMac();
    
    my $sourcessl = join( '/', ( $self->trunkroot,  'libs',
                                 $self->citrusos,
                                 $self->architecture,
                                 'bin/openssl'
                                )
                    );
    my $targetssl = join( '/', ( $self->installprefix,  'bin/openssl' ) );
    
    if(CP::IsWindows()) {
        $sourcessl .= '.exe';
        $targetssl .= '.exe';
    }
    
    unlink($targetssl);
    File::Copy::copy( $sourcessl , $targetssl ) or die qq(Failed to install openssl executable $!);
    chmod(0755, $targetssl);
}

1;
