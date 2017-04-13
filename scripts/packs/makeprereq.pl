#########################################################################################
# Description:  Install Base Prerequisites
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

use strict;
use warnings;
use Citrus;

my $perlinstallroot = Citrus::RootPath();
my $vendorconfig  = qq($perlinstallroot/vendor/lib/auto/share/dist/Citrus/config/configvendor.pm);
my $privlibconfig = qq($perlinstallroot/vendor/lib/auto/share/dist/Citrus/config/configprivlib.pm);

# UNIVERSAL::require;

my $command = qq(cpan -j $vendorconfig -i UNIVERSAL::require);
system($command) and die qq(Command $command failed);

# Class::Accessor
$command = qq(cpan -j $vendorconfig -i Class::Accessor);
system($command) and die qq(Command $command failed);

# File::Copy::Recursive
$command = qq(cpan -j $vendorconfig -i File::Copy::Recursive);
system($command) and die qq(Command $command failed);

# File::Slurp
$command = qq(cpan -j $vendorconfig -i File::Slurp);
system($command) and die qq(Command $command failed);

# Try::Tiny
$command = qq(cpan -j $vendorconfig -i Try::Tiny);
system($command) and die qq(Command $command failed);

# Win32::API

#if( $^O =~ /^mswin/i ) {
#    $command = qq(cpan -j $vendorconfig -i Win32::API);
#    system($command) and die qq(Command $command failed);
#}

# ExtUtils::FakeConfig
if( $^O =~ /^darwin/i ) {
    $command = qq(cpan -j $vendorconfig -i ExtUtils::FakeConfig);
    system($command) and die qq(Command $command failed);
}

1;
