#########################################################################################
# Package       CM::Build::Module::DBD_mysql
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Module::DBD_mysql;

#########################################################################################

use strict;
use warnings;
use CM::Build::Module::Base;
use base qw( CM::Build::Module::Base );
use Config;
use File::Copy;
use LocalCitrusBuildConfig;

sub new {
    my ($class, %params) = @_;
    
    $params{sourcename} = 'DBD-mysql-4.042';
    $params{builder} = 'eumm';
    # $params{patches} = [ 'mysql4023.patch' ];
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub do_makefile {
    my $self = shift;
    chdir( $self->buildpath );
    my $prefix = $self->installprefix;
    
    my $libroot = join( '/', ( $self->trunkroot, 'libs',
                               $self->citrusos,
                               $self->architecture,
                               ) );
    
    if( CP::IsWindows() ) {
        $libroot = join( '/', ( $self->trunkroot, 'win32', 'modules',
                               $self->architecture, 'mysql',
                               ) );
    }
    
    my %opt = (
        cflags => qq(-I${libroot}/include),
        testdb => LocalCitrusBuildConfig->get_mysql_test_var( 'testdb'),
        testhost => LocalCitrusBuildConfig->get_mysql_test_var( 'testhost'),
        testport => LocalCitrusBuildConfig->get_mysql_test_var( 'testport'),
        testuser  => LocalCitrusBuildConfig->get_mysql_test_var( 'testuser'),
        testpassword => LocalCitrusBuildConfig->get_mysql_test_var( 'testpassword'),
        'mysql_config' => qq($libroot/bin/mysql_config),
    );
    
    my $usedynamic64 = 0;
    
    # MySQL 64 bit works now !!
    #if( ( $self->citrusos eq 'linux') &&
    #    ( $self->architecture eq 'x64') ) {
    #    $usedynamic64 = 1;
    #}
    
    
    if( CP::IsWindows() ) {
        my $libs = '-L' . join( '/', ( $libroot, 'lib') );
        
        $opt{libs} = qq($libs -lmysql);
        
        # and create the export library
        my $libdir = qq($libroot/lib);
        my $libfile = 'libmysql.a';
        my $dllfile = 'libmysql.dll';
        my $command = qq(createimplibstdcall $dllfile);
        chdir( $libdir );
        system($command) and die qq(Could not create mysql import library);
        chdir( $self->buildpath );
        $opt{mysql_config} .= '.exe';
    } elsif( CP::IsMac() ) {
        my $libdir = join( '/', ( $libroot, 'lib') );
        $opt{libs} = qq(-L$libdir -lmysqlclient);
    } else {
        
        my $libdir = join( '/', ( $libroot, 'lib') );
        $opt{libs} = qq(-L$libdir -lmysqlclient);
        
        #if($usedynamic64) {
        #    # install the dynamic mysql lib and link to it
        #    my $dynamicname = 'libmysql.so.16.0.0';
        #    my $symlink1 = 'libmysql.so.16';
        #    my $symlink2 = 'libmysql.so';
        #    my $sourcelib = qq($libdir/$dynamicname);
        #    my $dlldir = $self->installprefix . '/dll';
        #    mkdir($dlldir, 0755) if !-d $dlldir;
        #    
        #    chdir($dlldir);
        #    
        #    for ( ($dynamicname, $symlink1, $symlink2) ) {
        #        unlink($_);
        #    }
        #    File::Copy::copy($sourcelib, $dynamicname) or die qq(Failed to copy $sourcelib);
        #    symlink($dynamicname, $symlink1) or die qq(Failed to symlink $symlink1);
        #    symlink($dynamicname, $symlink2) or die qq(Failed to symlink $symlink2);
        #    $opt{libs} = qq(-L$dlldir -lmysql);
        #    
        #    chdir( $self->buildpath );
        #    
        #} else {
        #    $opt{libs} = qq(-L$libdir -lmysqlclient);
        #}
    }
    
    my $command = qq(perl Makefile.PL PREFIX=$prefix);
    while (my($key, $value) = each %opt) {
        $command .= qq( --${key}=\"${value}\")
    }
    if( CP::IsLinux() ) {
        # we need to link using g++ as that build mysqlclient
        $command .= q( LD=g++);
    }
    {
        local $ENV;
        $ENV{LANG} = 'C';
        system( $command ) and die qq(Failed to Makefile);
    }
}


sub do_make_test {
    my $self = shift;
    return 1 unless LocalCitrusBuildConfig->do_dbd_mysql_tests();
    
    if( CP::IsWindows() ) {
        
        my $source = join( '/', ( $self->trunkroot, 'win32', 'modules',
                                $self->architecture, 'mysql', 'lib', 'libmysql.dll') );
        
        my $target = $self->buildpath . '/blib/arch/auto/DBD/mysql/libmysql.dll';
        File::Copy::copy( $source, $target ) or die qq(Could not copy libmysql.dll);
        
    }
    
    $self->SUPER::do_make_test( @_ );
}

sub get_prereq {
    return ( qw(  Devel::CheckLib )  );
}

1;
