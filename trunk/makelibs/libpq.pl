use strict;
use warnings;
use CM::Build;
my $build = CM::Build->new( CM::Build::Config->new );

use File::Copy;

my $prefix;

my $configtype = '';
my $extraflags = '';

my $trunkroot = $build->trunkroot;
my $arch      = $build->architecture;
my $buildroot = $build->buildroot;
my $withopenssl = '--with-openssl';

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
    
    $ENV{CPPFLAGS} = qq( -no-cpp-precomp -fno-common -no-cpp-precomp $CPPARCH -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -Duselargefiles -fno-merge-constants -fno-strict-aliasing -pipe);
    $ENV{CFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);
    $ENV{LDFLAGS} = qq( -L$libpath/lib -Wl,-search_paths_first $ARCHES -Wl,-syslibroot,$SDK -mmacosx-version-min=$MINVERSION -headerpad_max_install_names);
    $ENV{CXXFLAGS} = qq( -O3 -fno-common -no-cpp-precomp $ARCHES -B$SDK/usr/include/gcc -B$SDK/usr/lib/gcc -isystem/$SDK/usr/include -F$SDK/System/Library/Frameworks -mmacosx-version-min=$MINVERSION -fno-merge-constants -fno-strict-aliasing -pipe -I$libpath/include);    
    $prefix = $libpath;
    
} elsif(  $build->citrusos eq 'linux' ) {
   
    my $libroot = qq($trunkroot/libs/linux/$arch);
    $ENV{LANG} = 'C';
    my $newpath = qq($libroot/bin:$ENV{PATH});
    $ENV{PATH} = $newpath;
    my $stackflags = ( CM::IsEL3() ) ? '' : '-fstack-protector';
    my $commonflags = qq(-O2 -fno-merge-constants -fno-strict-aliasing -pipe $stackflags -fPIC -I$libroot/include);
    #$commonflags .= ' -Wl,-Bsymbolic' if $arch eq 'x64';
    $ENV{CFLAGS} = $commonflags;
    $ENV{CCFLAGS} = $commonflags;
    $ENV{CXXFLAGS} = $commonflags;
    $ENV{CPPFLAGS} = $commonflags;
    my $ldflags = qq(-L$libroot/lib -fPIC);
    #$ldflags .= ' -Wl,-Bsymbolic -Bsymbolic' if $arch eq 'x64';
    $ENV{LDFLAGS} = $ldflags; 
    $prefix = $libroot;
} elsif( $build->citrusos eq 'msw' ) {
    
    # require an msys build
    unless( CP::IsMSYS ) {
        die qq(Build libpq in MSYS on windows);
    }
    
    my $mgwhost = $build->mingwbuilder->mingwhost;
    my $libroot = qq($trunkroot/libs/msw/$arch);
    $prefix = $libroot;
    
    $prefix =~ s/^\/c/C:/i;
    
    my $commonflags = qq(-I$libroot/include);
    $ENV{CFLAGS} = $commonflags;
    $ENV{CCFLAGS} = $commonflags;
    $ENV{CXXFLAGS} = $commonflags;
    $ENV{CPPFLAGS} = $commonflags;
    
    my $ldflags = qq(-L$libroot/lib);
    $ENV{LDFLAGS} = $ldflags;
    
    $configtype = ( $arch eq 'x64') ? '' : '';
    #$extraflags =  ( $arch eq 'x64') ? qq(--build=$mgwhost --host=$mgwhost --target=$mgwhost) : '';
    $extraflags = qq(--build=$mgwhost --host=$mgwhost --target=$mgwhost);
    $withopenssl = '' if $arch eq 'x86';
}

if(1) {

    my $sourcename = 'postgresql-9.6.2';
    my $sourcetar = qq($trunkroot/libsource/${sourcename}.tar.gz);
    
    chdir($buildroot);
    
    my $command = qq(rm -rf $sourcename);
    system($command);
    
    $command = qq(tar xvzf $sourcetar);
    system($command) and die qq(Failed to extract $sourcename);
    
    chdir($sourcename);
    
    # copy and patch
    my $patchfile = ( $build->citrusos eq 'msw' ) ? 'pg-win.patch' : 'pg-unix.patch';
    my $patchsource = qq($trunkroot/libsource/$patchfile);
    
    File::Copy::copy($patchsource, $patchfile) or  die 'Failed to copy patch';
    system(qq(patch -lNp1 --input=$patchfile)) and die 'Failed to patch source';
    
    $command = qq(./configure ${configtype} $withopenssl --prefix=${prefix} ${extraflags});
    system($command);
    system('make') and die qq(failed in make);
    system('make install-strip') and die qq(failed in make install);
    
}

# get rid of shared libs created
if( $build->citrusos eq 'osx' ) {
    my $libroot = qq($trunkroot/libs/osx/$arch/lib);
    opendir( my $dir, $libroot) or die qq(failed opening directory for shared libs at $libroot : $!);
    my @files = grep { /^libpq\..+\.dylib/ || /^libpq\.dylib/ } readdir( $dir );
    closedir($dir);
    
    if( @files ) {
        print qq(Removing shared libraries\n);
        for my $libname ( @files ) {
            unlink( qq($libroot/$libname));
            print qq(  removed $libname\n);
        }
    }
}

if( $build->citrusos eq 'linux' ) {
    my $libroot = qq($trunkroot/libs/linux/$arch/lib);
    opendir( my $dir, $libroot) or die qq(failed opening directory for shared libs at $libroot : $!);
    my @files = grep { /^libpq\.so.*/  } readdir( $dir );
    closedir($dir);
    
    if( @files ) {
        print qq(Removing shared libraries\n);
        for my $libname ( @files ) {
            unlink( qq($libroot/$libname));
            print qq(  removed $libname\n);
        }
    }
}
