use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );
use File::Copy;

my $prefix;
my $do64 = '';
my $configextra = 'no-shared';

my $trunkroot = $build->trunkroot;
my $arch      = $build->architecture;
my $buildroot = $build->buildroot; 

my $MACOSXMINVERSION;

if( $build->citrusos eq 'osx' ) {
    my($SDK, $ARCHES, $CPPARCH);
    $SDK = $build->macsdk;
    $MACOSXMINVERSION = $build->macminversion;
    if( $arch eq 'u32' ) {
        $ARCHES = '-arch ppc';
        $CPPARCH = '-arch ppc';
        $configextra = 'darwin-ppc-cc no-shared';
    }
    if( $arch eq 'i32' ) {
        $ARCHES = '-arch i386';
        $CPPARCH = '-arch i386';
        $configextra = 'darwin-i386-cc no-shared';
    }
    if( $arch eq 'i64' ) {
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
        $configextra = 'darwin64-x86_64-cc no-shared';
    }
    
    # die qq( Cannot build Mac OS X OpenSSL );
        
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq( -no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MACOSXMINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS}   = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MACOSXMINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -Wa,--noexecstack -I$libpath/include);
    $ENV{LDFLAGS}  = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MACOSXMINVERSION -headerpad_max_install_names -Wl,-z,noexecstack );
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MACOSXMINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -Wa,--noexecstack -I$libpath/include);    
    $prefix = $libpath;
} elsif( $build->citrusos eq 'linux' ) {
    
    my $libroot = qq($trunkroot/libs/linux/$arch);
    
    $configextra = 'shared' if $arch eq 'x64';
    
    my $newpath = qq($libroot/bin:$ENV{PATH});
    $ENV{PATH} = $newpath;
    #my $commonflags = qq(-O2 -fno-merge-constants -fno-strict-aliasing -pipe -fPIC -I$libroot/include -Wa,--noexecstack);
    my $commonflags = qq(-fPIC -I$libroot/include -Wa,--noexecstack);
    #$commonflags .= ' -Wl,-Bsymbolic'  if $arch eq 'x64';
    $ENV{CFLAGS} = $commonflags;
    $ENV{CCFLAGS} = $commonflags;
    $ENV{CXXFLAGS} = $commonflags;
    $ENV{CPPFLAGS} = $commonflags;
    
    my $linkerflags = qq(-fPIC -Wl,-z,noexecstack -L$libroot/lib);
    #$linkerflags .= ' -Wl,-Bsymbolic -Bsymbolic'  if $arch eq 'x64';
    
    $ENV{LDFLAGS} = $linkerflags;
    
    $prefix = $libroot;
    
} elsif( $build->citrusos eq 'msw' ) {
    # require an msys build
    unless( CP::IsMSYS ) {
        die qq(Build openssl in MSYS on windows);
    }
    
    my $libroot = qq($trunkroot/libs/msw/$arch);
    $prefix = $libroot;
    $prefix =~ s/^\/c/C:/i;
    
    my $mgwhost = $build->mingwbuilder->mingwhost;
    
    my $configextraprefix = ( $arch eq 'x64') ? 'mingw64' : 'mingw';
    $configextra = qq($configextraprefix $configextra);
}

my $sourcename = 'openssl-1.0.2k';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);

chdir($buildroot);

my $command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);

my $configcmd = ( $build->citrusos eq 'linux' ) ? './config' : './configure';

$command = qq($configcmd $configextra zlib -L$prefix/lib --prefix=$prefix );
system($command);

# patch makefile on Mac
if( $build->citrusos eq 'osx' ) {
    $command = qq(sed -ie "s/^CFLAG= -/CFLAG=  -mmacosx-version-min=$MACOSXMINVERSION -/" "Makefile");
    system($command) and die 'failed to patch OSX makefile';
}

system('make') and die qq(failed in make);

system('make test') and die qq(failed in make);
system('make install') and die qq(failed in make install);


if( $build->citrusos eq 'msw' ) {
    # copy libs to names that some
    # modules insist on
    my $libdir = qq($trunkroot/libs/msw/$arch/lib);
    File::Copy::copy(qq($libdir/libcrypto.a), qq($libdir/libeay32.a));
    File::Copy::copy(qq($libdir/libssl.a), qq($libdir/libssleay32.a));
}

if( $build->citrusos eq 'linux' ) {
    my $libroot = qq($trunkroot/libs/linux/$arch/lib);
    opendir( my $dir, $libroot) or die qq(failed opening directory for shared libs at $libroot : $!);
    my @files = grep { /^libcrypto\.so.*/ || /^libssl\.so.*/ } readdir( $dir );
    closedir($dir);
    
    if( @files ) {
        print qq(Removing shared libraries\n);
        for my $libname ( @files ) {
            unlink( qq($libroot/$libname));
            print qq(  removed $libname\n);
        }
    }
}

1;

