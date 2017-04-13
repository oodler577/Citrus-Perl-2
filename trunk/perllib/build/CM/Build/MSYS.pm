package CM::Build::MSYS;

use lib '/c/usr/local/citrusbuild/trunk/perllib/msys';

if($^O ne 'msys') {
    die 'MSYS module loaded in none MSYS environment';
}

1;

__END__

