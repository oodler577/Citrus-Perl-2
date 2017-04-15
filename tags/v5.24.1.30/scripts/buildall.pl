#########################################################################################
# Description:  Build Everything. Call from within built perl
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

use strict;
use warnings;
use Citrus;
if( $^O =~ /msys/) {
    die 'do not run this under msys';
}

my $iswindows = ( $^O =~ /^mswin/i );

my $runperl =  ( $iswindows ) ? 'runperl' : './runperl.sh';

# Prerequisites

# the database test config module has to be there
{
    my $dbmodule = ( $iswindows ) ? 'C:/usr/local/citrusbuild' : '/usr/local/citrusbuild';
    $dbmodule .= '/trunk/perllib/build/LocalCitrusBuildConfig.pm';
    unless( -f $dbmodule ) {
        print qq(You must provide a local configuration for tests in a custom local module at\n);
        print qq(../trunk/perllib/build/LocalCitrusBuildConfig.pm\n);
        print qq(You can use LocalCitrusBuildConfig.pm.example in the same directory as a template\n);
        die 'no local build config';
    }
}

my @prescripts = qw( installbaseconfig.pl makeprereq.pl );

for my $perlscript ( @prescripts ) {
    system(qq($runperl $perlscript)) and die qq(Failed to run $perlscript);
}

my @generic = (
  'Build', 'Core', 'Vendor', 'Citrus', 'Exec', 'Crypto',
  'Network', 'Database', 'Packager', 'Updates'
);

my @wx30 = ( 'WxWidgets30', 'Wx30', 'WxExtra30', 'WxBundle30' );
my @wx28 = ( 'WxWidgets28', 'Wx28', 'WxExtra28', 'WxBundle28' );

for my $package ( @generic ) {
    system(qq($runperl makepackage.pl $package)) and die qq(Failed to make package $package);
    system(qq($runperl installpackage.pl $package)) and die qq(Failed to install package $package);
}

my $flavour = Citrus::Flavour();
my $arch = Citrus::Architecture();

my ( $citrusis28, $citrusis30 );
if( $arch eq 'u32' || $arch eq 'i32' ) {
    $citrusis28 = 1;
    $citrusis30 = 0;
} else {
    $citrusis28 = 0;
    $citrusis30 = 1;
}

if( $citrusis30 ) {
    make_wx30();
} elsif( $citrusis28) {
    make wx28();
}

system(qq($runperl makesrclic.pl)) and die qq(Failed to make exec source and licences);
system(qq($runperl createrepository.pl)) and die qq(Failed to create repository);

sub make_wx28 {
    for my $package ( @wx28 ) {
        system(qq($runperl makepackage.pl $package)) and die qq(Failed to make package $package);
        system(qq($runperl installpackage.pl $package)) and die qq(Failed to install package $package);
        #if( $citrusis28 && $package eq 'Wx28' ) {
        #    system(qq($runperl makecitruswx.pl)) and die qq(Failed to make Citrus Wx);
        #}
    }
}
    
sub make_wx30{
    for my $package ( @wx30 ) {
        system(qq($runperl makepackage.pl $package)) and die qq(Failed to make package $package);
        system(qq($runperl installpackage.pl $package)) and die qq(Failed to install package $package);
        #if( $citrusis30 && $package eq 'Wx30' ) {
        #    system(qq($runperl makecitruswx.pl)) and die qq(Failed to make Citrus Wx);
        #}        
    }
}

sub remove_wx28 {
    for my $package ( @wx28 ) {
        system(qq($runperl removepackage.pl $package)) and die qq(Failed to remove package $package);
    }
}
    
sub remove_wx30{
    for my $package ( @wx30 ) {
        system(qq($runperl removepackage.pl $package)) and die qq(Failed to remove package $package);
    }
}

1;
