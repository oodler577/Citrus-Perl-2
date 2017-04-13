#########################################################################################
# Package       CM::Build::Module::Crypt-SSLeay
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::Crypt_SSLeay;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use Config;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'Crypt-SSLeay-0.72';
    $params{builder} = 'eumm';
    #$params{patches} = [ 'crypt-ssleay.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $openssllib = $self->libroot;
    
    my $command = qq(perl Makefile.PL --lib=$openssllib --static --no-live-tests PREFIX=$prefix LIBS=\"-lssl -lcrypto -lz\");
    
    if( ($self->citrusos eq 'linux') ) {
        $command .= qq( CCFLAGS=\"-I$openssllib/include $Config{ccflags} -Wl,-Bsymbolic\" LDFLAGS=\"-L$openssllib/lib $Config{ldflags} -Wl,-Bsymbolic\" LDDLFLAGS=\"-L$openssllib/lib $Config{lddlflags} -Wl,-Bsymbolic\");
    }
    
    system( $command ) and die qq(Failed to Makefile);
}

sub get_prereq {
    return ( qw(  Path::Class )  );
}

1;
