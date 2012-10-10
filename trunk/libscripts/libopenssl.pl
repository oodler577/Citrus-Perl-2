use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );
use File::Copy;

my $prefix;
my $do64 = '';
my $ismacdualbuild = 0;
my $configextra = 'no-shared';

my $trunkroot = $build->trunkroot;
my $arch      = $build->architecture;
my $buildroot = $build->buildroot; 

if( $build->citrusos eq 'osx' ) {
    my($SDK, $MINVERSION, $ARCHES, $CPPARCH);
    $SDK = $build->macsdk;
    $MINVERSION = $build->macminversion;
    if( $arch eq 'u32' ) {
        $ARCHES = '-arch ppc';
        $CPPARCH = '-arch ppc';
        $ismacdualbuild = 1;
        $configextra = 'darwin-ppc-cc no-shared';
    }
    if( $arch eq 'i32' ) {
        $ARCHES = '-arch i386';
        $CPPARCH = '-arch i386';
    }
    if( $arch eq 'i64' ) {
        $ARCHES = '-arch x86_64';
        $CPPARCH = '-arch x86_64';
    }
    
    die qq( Cannot build Mac OS X OpenSSL );
        
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq( -no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS}   = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -Wa,--noexecstack -I$libpath/include);
    $ENV{LDFLAGS}  = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names -Wl,-z,noexecstack );
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -Wa,--noexecstack -I$libpath/include);    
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
    die qq(build openssl in MSYS);
    #Windows: MSYS build
    #./configure mingw zlib no-shared --prefix=C:/projects/CitrusManager/trunk/libs/msw/x86
    #./configure mingw64 zlib no-shared --prefix=C:/projects/CitrusManager/trunk/libs/msw/x64

}

my $sourcename = 'openssl-1.0.0d';
my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);

chdir($buildroot);

my $command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);

$command = qq(./config $configextra zlib -L$prefix/lib --prefix=$prefix );
system($command);
system('make') and die qq(failed in make);

if(!$ismacdualbuild) {
    system('make test') and die qq(failed in make);
    system('make install') and die qq(failed in make install);
    exit(0);
}

# MAC ONLY FROM HERE ON IN
# Install the ppc binaries

for my $staticbase ( qw( libcrypto libssl ) ) {
    my $targetlib = qq($prefix/lib/${staticbase}-ppc.a);
    my $sourcelib = qq(${staticbase}.a);
    File::Copy::copy($sourcelib, $targetlib) or die qq(Failed to copy PPC $sourcelib);
}

{
    my $staticbinary = 'openssl';
    my $targetbin   = qq($prefix/bin/${staticbinary}-ppc);
    my $sourcebin   = qq(apps/$staticbinary);
    File::Copy::copy($sourcebin, $targetbin) or die qq(Failed to copy PPC $sourcebin);
}

{

    my($SDK, $MINVERSION, $ARCHES, $CPPARCH);
    $SDK = $build->macsdk;
    $MINVERSION = '10.4';
    $ARCHES = '-arch i386';
    $CPPARCH = '-arch i386';
    
    my $libpath = qq($trunkroot/libs/osx/$arch);
    
    $ENV{CPPFLAGS} = qq(-no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    
    $prefix = $libpath;
} 


# SECOND MAC BUILD
print qq(STARTING SECOND OSX ppc build\n);
sleep 2;

$configextra = '';

chdir($buildroot);

$command = qq(rm -rf $sourcename);
system($command);

$command = qq(tar xvzf $sourcetar);
system($command) and die qq(Failed to extract $sourcename);

chdir($sourcename);

$command = qq(./config zlib no-shared -L$prefix/lib --prefix=$prefix );
system($command);
system('make') and die qq(failed in make);
system('make test') and die qq(failed in make);
system('make install') and die qq(failed in make install);

for my $staticbase ( qw( libcrypto libssl ) ) {
    my $finallib   = qq($prefix/lib/${staticbase}.a);
    my $archlib386 = qq($prefix/lib/${staticbase}-i386.a);
    my $archlibppc = qq($prefix/lib/${staticbase}-ppc.a);
    die qq(Could not find i386 $staticbase) if !-f $finallib;
    rename( $finallib, $archlib386 );
    $command = qq(lipo -create $archlibppc $archlib386 -output $finallib);
    system($command)and die qq(Failed to lipo $staticbase);
}

{
    my $staticbinary = 'openssl';
    my $finalbin   = qq($prefix/bin/${staticbinary});
    my $archbin386 = qq($prefix/bin/${staticbinary}-i386);
    my $archbinppc = qq($prefix/bin/${staticbinary}-ppc);
    die qq(Could not find i386 $staticbinary) if !-f $finalbin;
    rename( $finalbin, $archbin386 );
    $command = qq(lipo -create $archbinppc $archbin386 -output $finalbin);
    system($command)and die qq(Failed to lipo $staticbinary);
    chmod( 0755, $finalbin );
}

1;

