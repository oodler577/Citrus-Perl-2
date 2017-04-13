#########################################################################################
# Package       CM::Build::Module::DBD_Pg
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::DBD_Pg;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use Config;
use LocalCitrusBuildConfig;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'DBD-Pg-3.5.3';
    $params{builder} = 'eumm';
    $params{patches} = [ 'DBD-Pg-3.5.3.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $libroot = $self->libroot;
    
    local $ENV;
    
    $ENV{LANG} = 'C';
    
    $ENV{DBI_DSN}  = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_DSN');
    $ENV{DBI_USER} = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_USER');
    $ENV{DBI_PASS} = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_PASS');
    
    $ENV{POSTGRES_INCLUDE}= qq($libroot/include);
    $ENV{POSTGRES_LIB} = qq($libroot/lib);
    $ENV{POSTGRES_HOME} = $libroot;
    
    my $command = qq(perl Makefile.PL PREFIX=$prefix);
    
    if( ( $self->citrusos eq 'linux') &&
        ($self->architecture eq 'x64') ) {
        $command .= qq( CCFLAGS=\"$Config{ccflags} -DPGLIBVERSION=90602 -DPGDEFPORT=5432 -Wl,-Bsymbolic\"  LDFLAGS=\"$Config{ldflags} -Wl,-Bsymbolic\" LDDLFLAGS=\"$Config{lddlflags} -Wl,-Bsymbolic\");
    }
    
    system( $command ) and die qq(Failed to Makefile);
    
    delete ( $ENV{DBI_DSN} );
    delete ( $ENV{DBI_USER} );
    delete ( $ENV{DBI_PASS} );
}

sub do_make_test {
    my $self = shift;
    
    return 1 unless LocalCitrusBuildConfig->do_dbd_pg_tests();
    
    if( CP::IsWindows() ) {
        my $source = join( '/',( $self->libroot, 'lib', 'libpq.dll') );
        my $target = $self->buildpath . '/blib/arch/auto/DBD/Pg/libpq.dll';
        File::Copy::copy( $source, $target ) or die qq(Could not copy libpq.dll);
        system(qq(strip $target)) && die 'failed to strip target libpq.dll';
    }
    
    $ENV{DBI_DSN}  = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_DSN');
    $ENV{DBI_USER} = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_USER');
    $ENV{DBI_PASS} = LocalCitrusBuildConfig->get_pg_test_var( 'DBI_PASS');
    
    $self->SUPER::do_make_test( @_ );
    
    delete ( $ENV{DBI_DSN} );
    delete ( $ENV{DBI_USER} );
    delete ( $ENV{DBI_PASS} );
}

1;
