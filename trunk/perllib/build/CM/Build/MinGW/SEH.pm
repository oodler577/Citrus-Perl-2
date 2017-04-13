#########################################################################################
# Package       CM::Build::MinGW::SEH
# Copyright:    Copyright (c) 2017 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::MinGW::SEH;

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
    
        
    my %params = (
        mainzip      => qq(x86_64-4.9.3-release-posix-seh-rt_v5-rev1.2.7z),
        mingwarch    => qq(x86_64-w64-mingw32),
        mingwhost    => qq(x86_64-w64-mingw32),
        hostinclude  => qq(x86_64-w64-mingw32\\include),
        hostlibrary  => qq(x86_64-w64-mingw32\\lib),
        hostbin      => qq(x86_64-w64-mingw32\\bin),
        headname     => 'mingw64',
        mingwversion => $reldate,
        mingwrelease => $relnumb,
        gccversion   => $relgcc,
        perlbin => [ qw( libgcc_s_seh-1.dll libatomic-1.dll libgfortran-3.dll
                         libgomp-1.dll libquadmath-0.dll libssp-0.dll
                         libstdc++-6.dll libwinpthread-1.dll ) ],
    );
    
    my $self = $class->SUPER::new(\%params);
    return $self;
}

1;
