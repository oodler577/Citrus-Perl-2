use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );
use File::Copy;

my $prefix;
my $configflags;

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
    
    #$configflags = '--disable-static --enable-shared';
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
} elsif( $build->citrusos eq 'linux' ) {
    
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
    $configflags = qq()
} elsif(  $build->citrusos eq 'msw' ) {
    die qq(No Windows Plan for Font Config - not used);
    # not needed
}


my $sourcename = 'fontconfig-2.8.0';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);

chdir($buildroot);

my $command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);

$command = qq(./configure --disable-shared --sysconfdir=/etc -localstatedir=/var --disable-docs --without-add-fonts --docdir=$prefix/doc/fontconfig-2.8.0 --prefix=$prefix);
system($command);
system('make') and die qq(failed in make);
system('make install') and die qq(failed in make install);



