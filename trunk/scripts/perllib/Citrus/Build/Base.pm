package Citrus::Build::Base;
use strict;
use warnings;
use parent qw( Exporter );

my $config = {
    perl      => { '5.20.1' => {} },
    os        => {
        msys   => {
            'x86'    => {},
            'x86_64' => {},
            },
        linux  => {
            'x86'    => {},
            'x86_64' => {},
            },
        darwin => {
            'x86_64' => {},
            },
        },
    mingw => {
        arch => {
            'x86'    => {
                source  => '/c/mingw492/archives/mingw-perl-gcc-4.9.2-i686-1.0.7z',
                base    => 'mingw32',
                perlbin => [ qw( bin/libgcc_s_sjlj-1.dll bin/libatomic-1.dll bin/libgfortran-3.dll
                                 bin/libgomp-1.dll bin/libquadmath-0.dll bin/libssp-0.dll
                                 bin/libstdc++-6.dll bin/libwinpthread-1.dll ) ],
                },
            'x86_64' => {
                source  => '/c/mingw492/archives/mingw-perl-gcc-4.9.2-x86_64-1.0.7z',
                base    => 'mingw64',
                perlbin => [ qw( bin/libgcc_s_seh-1.dll bin/libatomic-1.dll bin/libgfortran-3.dll
                                 bin/libgomp-1.dll bin/libquadmath-0.dll bin/libssp-0.dll
                                 bin/libstdc++-6.dll bin/libwinpthread-1.dll ) ],
                },
            },
        version => '4.9.2',
        
    },
    
};

sub new {
    my ($class, $perl, $arch, $release ) = @_;
    my $os = $^O;
    
    if ($os =~ /^mswin/i) {
       die qq(On MS Windows you must run using the MSYS2 environment as used to create the MinGW compiler);
    }
    
    unless( exists($config->{perl}->{$perl}) ) {
        die qq(Perl $perl cannot be configured);
    }
    
    unless( exists($config->{os}->{$os}) ) {
        die qq(OS $os is not supported);
    }
    
    unless( exists($config->{os}->{$os}->{$arch}) ) {
        die qq(Architecture $arch is not supported on $os);
    }
    
    my $buildroot = ( $os ne 'msys' ) ? '/usr/local/citrusbuild' : '/c/usr/local/citrusbuild';
    
    if ($os ne 'msys') {
        # check if $buildroot is writable
        unless( -w $buildroot ) {
            print qq(You must create the top level directory for citrus builds at $buildroot\n);
            print qq(sudo mkdir $buildroot\n);
            print qq(sudo mkdir $buildroot\n);
            print qq(sudo chmod 0777 $buildroot\n);
            exit(1);
        }
    }
    
    # make dirs
    system(qq(mkdir -p $buildroot/download)) and die 'failed to create download directory';
    
    my $sysname = ( $^O eq 'msys' ) ? 'msw' : ( $^O eq 'darwin' ) ? 'osx' : 'linux';
    
    my $signature = qq(${perl}_${sysname}_${arch}_rel_${release});
    $signature =~ s/\./_/g;
    
    my @perlparts = split(/\./, $perl);
    my $perlmajor = qq($perlparts[0].$perlparts[1]);
    my $perlminor = $perlparts[2];
    
    my $perlroot  = qq($buildroot/releasebuild/buildpathpadding/$signature/perl);
    my $maxpath   = length($perlroot);
    # on Windows our max path will be 1 char less as our msys path begins /c/usr but the win path is C:/usr
    $maxpath-- if $^O eq 'msys';
    my $mingwname = ( $arch eq 'x86') ? 'mingw32' : 'mingw64';
    my $mingwroot = qq($perlroot/$mingwname);
    
    my $instargs = {
        os        => $os,
        arch      => $arch,
        perlver   => $perl,
        release   => $release,
        buildroot => $buildroot,
        signature => $signature,
        sysname   => $sysname,
        perlmajor => $perlmajor,
        perlminor => $perlminor,
        maxpath   => $maxpath,
        perlroot  => $perlroot,
        mingwname => $mingwname,
        mingwroot => $mingwroot,
        mingwszip => $config->{mingw}->{arch}->{$arch}->{source},
        mingwlibs => $config->{mingw}->{arch}->{$arch}->{perlbin},
    };
    
    my $self = bless $instargs, $class;
    
    print qq(Build Perl with configuration:\n);
    for my $cval ( sort keys( %$instargs ) ) {
        print qq(\t$cval = $instargs->{$cval}\n);
    }
    
    
    return $self;
}

sub getvar {
    my($self, $varname) = @_;
    die qq(varname $varname does not exists) unless exists($self->{$varname});
    return $self->{$varname};
}

sub system_path {
    my ($self, $path, $slash) = @_;
    return $path unless $^O eq 'msys';
    $path =~ s/^[\/\/]//;
    $path =~ s/^(.{1})(.*)$/\u${1}:${2}/;
    if ($slash) {
        $path =~ s/\//\\/g;
    }
    
    return $path;
}

sub build_perl {
    my $self = shift;
    $self->install_mingw() if $^O eq 'msys';
    
    # get the source;
    my $url = 'http://www.cpan.org/src/5.0';
    my $filename = 'perl-' . $self->getvar('perlver') . '.tar.gz';
    my $source = $self->download_file($url, $filename);
    
    
    my $buildpath = $self->getvar('buildroot') . '/build/' . $self->getvar('arch') . '/perl';
    if ( -d $buildpath ) {
        print qq(Removing existing source\n);
        #system(qq(rm -rf $buildpath)) and die qq(failed to remove $buildpath);
        $self->delete_path($buildpath);
    }
    print qq(Extracting source\n);
    system(qq(mkdir -p $buildpath)) and die qq(failed to make $buildpath);
    system(qq(cd $buildpath \&\& tar xzf $source)) and die qq(failed to extract $source);
    print qq(Extract Complete\n);
}

sub install_mingw {
    my $self = shift;
    my $perlroot = $self->getvar('perlroot');
    my $mingwroot = $self->getvar('mingwroot');
    # make the perl bin
    system(qq(mkdir -p $perlroot/bin)) and die qq(failed to make $perlroot/bin);
    
    my $basename = $self->getvar('mingwname');
    
    # extract mingw
    print qq(Extracting $basename\n);
    
    if ( -d $mingwroot ) {
        print qq(MinGW installation already exists\n);
    } else {
    
        my $msrc = $self->getvar('mingwszip');
            
        system(qq(cd $perlroot \&\& 7za x $msrc > /dev/null)) and die qq(failed to extract mingw);
    }
    
    print qq(Installing mingw dlls\n);
    
    my $dlls = $self->getvar('mingwlibs');
    for my $fname( @$dlls ) {
        my $source = qq($mingwroot/$fname);
        my $target = qq($perlroot/$fname);
        system(qq(cp -fP $source $target)) and die qq(failed to copy $fname);
    }
    
    print qq($basename extract complete\n);
}


sub download_file {
    my($self, $remotepath, $filename) = @_;
    
    print qq(Downloading $filename\n);
    my $downroot = $self->getvar('buildroot') . '/download';
    
    my $localfile = qq($downroot/$filename);
    
    unless ( -e $localfile ) {
        my $cmd = qq(wget --tries=10 --timeout=20 --wait=2 --no-check-certificate $remotepath/$filename -O $localfile > /dev/null);
        system($cmd) and die qq(failed to download $filename);
    }
    die qq(failed to download $filename) unless -e $localfile;
    print qq(Download complete\n);
    return $localfile;
}

sub delete_path {
    my($self, $path) = @_;
    print qq(Deleting $path\n);
    system(qq(rm -rf $path)) and die qq(failed to delete $path);
}


1;

__END__

