use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

my $prefix;
my $cmdprefix = '';
my $triplet;
my $trunkroot = $build->trunkroot;
my $arch      = $build->architecture;
my $buildroot = $build->buildroot; 

if( $build->citrusos eq 'osx' ) {
    my($SDK, $MINVERSION, $ARCHES, $CPPARCH);
    $SDK = $build->macsdk;
    $MINVERSION = $build->macminversion;
    if( $arch eq 'u32' ) {
        $ARCHES = '-arch ppc -arch i386';
        $CPPARCH = '-arch ppc';
    }
    if( $arch eq 'i32' ) {
        $ARCHES = '-arch i386';
        $CPPARCH = '-arch i386';
    }
    if( $arch eq 'i64' ) {
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
    }
    
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
} elsif(  $build->citrusos eq 'linux' ) {
    
    my $libroot = qq($trunkroot/libs/linux/$arch);
    
    my $newpath = qq($libroot/bin:$ENV{PATH});
    $ENV{PATH} = $newpath;
    my $stackflags = ( CM::IsEL3() ) ? '' : '-fstack-protector';
    my $commonflags = qq(-O2 -Wall -Winline -fno-merge-constants -fno-strict-aliasing -pipe $stackflags -fPIC -D_FILE_OFFSET_BITS=64 -I$libroot/include);
    $ENV{CFLAGS} = $commonflags;
    $ENV{CCFLAGS} = $commonflags;
    $ENV{CXXFLAGS} = $commonflags;
    $ENV{CPPFLAGS} = $commonflags;
    $ENV{LDFLAGS} = qq(-fPIC -L$libroot/lib); 
    $prefix = $libroot;
} elsif(  $build->citrusos eq 'msw' ) {
    
    my $libroot = qq($trunkroot/libs/msw/$arch);
    $cmdprefix = qq($trunkroot/msys/msys sh );
    $cmdprefix = qq($trunkroot/msys/bin/sh -e );
    $prefix = $libroot;
    $triplet = ( $arch eq 'x86' ) ? 'i686-w64-mingw32' : 'x86_64-w64-mingw32';
}


my $sourcename = 'xz-5.0.3';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.bz2);

chdir($buildroot);

my $command = qq(${cmdprefix}rm -rf $sourcename);
system($command);

$command = qq(${cmdprefix}tar xvjf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);

$command = qq(${cmdprefix}./configure --prefix=$prefix --disable-xz --disable-xzdec -disable-lzmadec --disable-lzmainfo );
$command .= qq(--disable-lzma-links --disable-scripts --disable-shared --without-libiconv-prefix --without-libintl-prefix );
$command .= qq(--disable-nls );
if( $triplet ) { $command .= qq(--build=$triplet ); }
system($command) and die qq(failed in configure);
system('make') and die qq(failed in make);
system(qq(make install)) and die qq(failed in make install);
