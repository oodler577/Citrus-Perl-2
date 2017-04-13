package CM::Build::MSYS;

our $perl_lib_root;

BEGIN {
    if( $^O =~ /msys/i ) {
        $perl_lib_root = '/c/usr/local/citrusbuild/trunk/perllib';
    } elsif( $^O =~ /^mswin/i ) {
        $perl_lib_root = 'C:/usr/local/citrusbuild/trunk/perllib';
    } else {
        $perl_lib_root = '/usr/local/citrusbuild/trunk/perllib';
    }
}

use lib qq($perl_lib_root/citrus);

1;

__END__

