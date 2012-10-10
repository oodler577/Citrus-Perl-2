use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

my $prefix;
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
        $ENV{PATH} = '/Users/markdootson/mytools/bin:' . $ENV{PATH};
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
    }
    
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
} elsif($build->citrusos eq 'linux' ) {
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
} else {
    die q(Build under MSYS on Windows);
    #Windows MSYS

    #$ ./configure --enable-static --prefix=/c/Projects/CitrusManager/trunk/libs/msw/x86
    #$ ./configure --enable-static --prefix=/c/Projects/CitrusManager/trunk/libs/msw/x64
    #AND copy .libs directory to target putting symlink & lib in top level lib dir
}


my $sourcename = 'libjpeg';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);

chdir($buildroot);

my $command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);
chmod(0777, 'configure');
chmod(0777, 'ltconfig');
$command = 'cp /usr/share/libtool/config/config.sub .';
system($command);
$command = 'cp /usr/share/libtool/config/config.guess .';
system($command);
$command = 'cp /usr/share/libtool/config.sub .';
system($command);
$command = 'cp /usr/share/libtool/config.guess .';
system($command);
$command = 'cp /Users/markdootson/mytools/share/libtool/config/config.sub .';
system($command);
$command = 'cp /Users/markdootson/mytools/share/libtool/config/config.guess .';
system($command);
chmod(0777, 'config.sub');
chmod(0777, 'config.guess');

$command = qq(./configure --enable-static --prefix=$prefix);
system($command);
system('make') and die qq(failed in make);
system('make install') and die qq(failed in make install);
print qq(MANUAL INSTALL OF LIBS NAD HEADERS REQUIRED\n);
