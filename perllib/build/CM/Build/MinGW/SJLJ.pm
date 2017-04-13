#########################################################################################
# Package       CM::Build::MinGW::SEH
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::MinGW::SJLJ;

#########################################################################################

use strict;
use warnings;
use CM::Build::MinGW;
use base qw( CM::Build::MinGW );
use CM;

# this version settings
my $reldate = '20170331';
my $relnumb = 15;
my $relgcc  = '4.9.3';

sub new {
    my $class = shift;
    
    my $arch  = CM::GetSystemArchitecture();
    my $wid   = ( $arch eq 'x64' ) ? 'w64' : 'w32';
    my $mhead = ( $arch eq 'x64' ) ? 'mingw64' : 'mingw32';
    my $trip1 = ( $arch eq 'x64' ) ? 'x86_64' : 'i686';
    
    my $host = qq(${trip1}-w64-${mhead});
    
    my %params = (
        mainzip      => qq(${trip1}-4.9.3-release-posix-sjlj-rt_v5-rev1.2.7z),
        mingwarch    => qq(${trip1}-w64-mingw32),
        mingwhost    => qq($host),
        hostinclude  => qq($host\\include),
        hostlibrary  => qq($host\\lib),
        hostbin      => qq($host\\bin),
        headname     => $mhead,
        mingwversion => $reldate,
        mingwrelease => $relnumb,
        gccversion   => $relgcc,
        perlbin => [ qw( libgcc_s_sjlj-1.dll libatomic-1.dll libgfortran-3.dll
                         libgomp-1.dll libquadmath-0.dll libssp-0.dll
                         libstdc++-6.dll libwinpthread-1.dll ) ],
    );
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
