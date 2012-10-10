use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

my $prefix;
my $tarprog = 'tar';
my $cmakeflavour = ' ';
my $gdarchitectures = ' ';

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
        $gdarchitectures = qq( -DENABLE_FONTCONFIG=0 -DENABLE_XPM=0 -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"i386;ppc\" );
    } elsif( $arch eq 'i32' ) {
        $ARCHES = '-arch i386';
        $CPPARCH = '-arch i386';
        $gdarchitectures = qq( -DENABLE_FONTCONFIG=0 -DENABLE_XPM=0 -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"i386\" );

    } elsif( $arch eq 'i64' ) {
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
        $gdarchitectures = qq( -DENABLE_FONTCONFIG=0 -DENABLE_XPM=0 -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"x86_64\" );
    }
    
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
} elsif(  $Citrus::Config::pathconfig->{'citrusos'} eq 'linux' ) {
    my $libroot = qq($trunkroot/libs/linux/$arch);
    
    my $newpath = qq($libroot/bin:$ENV{PATH});
    $ENV{PATH} = $newpath;
    my $stackflags = ( CM::IsEL3() ) ? '' : '-fstack-protector';
    my $commonflags = qq(-O2 -fno-merge-constants -fno-strict-aliasing -pipe $stackflags -fPIC -I$libroot/include);
    $ENV{CFLAGS} = $commonflags;
    $ENV{CCFLAGS} = $commonflags;
    $ENV{CXXFLAGS} = $commonflags;
    $ENV{CPPFLAGS} = $commonflags;
    $ENV{LDFLAGS} = qq(-L$libroot/lib -fPIC); 
    $prefix = $libroot;
    # on Linux we need FontConfig
    $gdarchitectures = qq( -DENABLE_FONTCONFIG=1 );
} elsif(  $Citrus::Config::pathconfig->{'citrusos'} eq 'msw' ) {
    $tarprog = 'bsdtar';
    my $arch = $Citrus::Config::pathconfig->{'citrusarch'};
    my $libroot = qq($trunkroot/libs/msw/$arch);
    $cmakeflavour = ' -G"MinGW Makefiles" ';
    $prefix = $libroot;
    
    # from notes - above should work
    # WINDOWS - remove -m32 flag in top CMAKEfiles.txt for 64 bit
    # cmake -G"MinGW Makefiles" -DCMAKE_INSTALL_PREFIX=C:\Projects\CitrusManager\trunk\libs\msw\x86 -DCMAKE_LIBRARY_PATH=C:\Projects\CitrusManager\trunk\libs\msw\x86\lib -DCMAKE_INCLUDE_PATH=C:\Projects\CitrusManager\trunk\libs\msw\x86\include -DENABLE_PNG=1 -DENABLE_FREETYPE=1 -DENABLE_JPEG=1 -DCMAKE_RELEASE_TYPE=RELEASE ..\
    # cmake -G"MinGW Makefiles" -DCMAKE_INSTALL_PREFIX=C:\Projects\CitrusManager\trunk\libs\msw\x64 -DCMAKE_LIBRARY_PATH=C:\Projects\CitrusManager\trunk\libs\msw\x64\lib -DCMAKE_INCLUDE_PATH=C:\Projects\CitrusManager\trunk\libs\msw\x64\include -DENABLE_PNG=1 -DENABLE_FREETYPE=1 -DENABLE_JPEG=1 -DCMAKE_RELEASE_TYPE=RELEASE ..\

}


my $sourcename = 'libgd';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);

chdir($buildroot);

my $command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);
mkdir('localbuild', 0777);
chdir('localbuild');

$command = qq(cmake${cmakeflavour}${gdarchitectures}-DCMAKE_INSTALL_PREFIX=$prefix -DCMAKE_LIBRARY_PATH=$prefix/lib -DCMAKE_INCLUDE_PATH=$prefix/include -DENABLE_PNG=1 -DENABLE_FREETYPE=1 -DENABLE_JPEG=1 -DCMAKE_RELEASE_TYPE=RELEASE ../);

system($command);
#system('make VERBOSE=1') and die qq(failed in make);
system('make') and die qq(failed in make);
system('make install') and die qq(failed in make install);
