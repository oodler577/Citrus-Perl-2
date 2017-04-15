use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

my $prefix;
my $tarprog = ( $build->citrusos eq 'msw' ) ? 'bsdtar' : 'tar';
my $cmakeflavour = ' ';

my $trunkroot = $build->trunkroot;
my $arch      = $build->architecture;
my $buildroot = $build->buildroot; 
my $osxarchitectures = ' ';
if( $build->citrusos eq 'osx' ) {
    my($SDK, $MINVERSION, $ARCHES, $CPPARCH);
    $SDK = $build->macsdk;
    $MINVERSION = $build->macminversion;
    
    my $cmakepath = qq(/Applications/CMake.app/Contents/bin);
    $ENV{PATH} = qq($cmakepath:$ENV{PATH});
    
    if( $arch eq 'u32' ) {
        $ARCHES = '-arch ppc -arch i386';
        $CPPARCH = '-arch ppc';
        $osxarchitectures = qq( -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"i386;ppc\" );
    }
    if( $arch eq 'i32' ) {
        $ARCHES = '-arch i386';
        $CPPARCH = '-arch i386';
        $osxarchitectures = qq( -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"i386\" );
    }
    if( $arch eq 'i64' ) {
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
        $osxarchitectures = qq( -DCMAKE_OSX_SYSROOT=\"$SDK\" -DCMAKE_OSX_ARCHITECTURES=\"x86_64\" );
    }
    
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
} elsif(  $build->citrusos eq 'linux' ) {
    $ENV{PATH} = '/usr/local/citrusbuild/cmake/bin:' . $ENV{PATH};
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
} elsif(  $build->citrusos eq 'msw' ) {
    print qq(The MySQL client library cannot be built under MinGW GCC. The library uses MSVC specific exception __try __except macros - so we use a pre-built dll\n);
    exit 0;
}

if(1) {
    
    my $sourcename = 'mysql-connector-c-6.1.9-src';
    my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);
    
    chdir($buildroot);
    
    my $command = qq(rm -rf $sourcename);
    system($command);
    
    $command = qq($tarprog xvzf $sourcetar);
    system($command) and die qq(Failed to extract $sourcename);
    
    chdir($sourcename);
    mkdir('localbuild', 0777);
    chdir('localbuild');
    
    $command = qq(cmake${cmakeflavour}${osxarchitectures} -DCMAKE_C_FLAGS=\"-fPIC\" -DCMAKE_CXX_FLAGS=\"-fPIC\" -DCMAKE_INSTALL_PREFIX=$prefix -DCMAKE_LIBRARY_PATH=$prefix/lib -DCMAKE_INCLUDE_PATH=$prefix/include -DWITH_EXTERNAL_ZLIB=1 -DCMAKE_BUILD_TYPE=Release ../);
    
    system($command);
    
    my $makeprog = ( $build->citrusos eq 'msw' ) ? 'gmake' : 'make';
    
    system($makeprog) and die qq(failed in make);
    system(qq($makeprog install)) and die qq(failed in make install);

}

# get rid of shared libs created
if( $build->citrusos eq 'osx' ) {
    my $libroot = qq($trunkroot/libs/osx/$arch/lib);
    opendir( my $dir, $libroot) or die qq(failed opening directory for shared libs at $libroot : $!);
    my @files = grep { /^libmysqlclient\..+\.dylib/ || /^libmysqlclient\.dylib/ } readdir( $dir );
    closedir($dir);
    
    if( @files ) {
        print qq(Removing shared libraries\n);
        for my $libname ( @files ) {
            unlink( qq($libroot/$libname));
            print qq(  removed $libname\n);
        }
    }
}

# get rid of shared libs created
if( $build->citrusos eq 'linux' ) {
    my $libroot = qq($trunkroot/libs/linux/$arch/lib);
    opendir( my $dir, $libroot) or die qq(failed opening directory for shared libs at $libroot : $!);
    my @files = grep { /^libmysqlclient\.so.*/ } readdir( $dir );
    closedir($dir);
    
    if( @files ) {
        print qq(Removing shared libraries\n);
        for my $libname ( @files ) {
            unlink( qq($libroot/$libname));
            print qq(  removed $libname\n);
        }
    }
}

