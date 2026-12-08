use strict;
use warnings;
use File::Spec;
use Citrus;
use FindBin;

my ($root) = @ARGV;
sub normalized_path {
    my $path = File::Spec->canonpath(shift);
    $path =~ s{\\}{/}g;
    $path =~ s{/$}{};
    return lc $path;
}
die "Expected Perl v5.24.1, found $^V\n" unless $^V eq v5.24.1;
my $observed = normalized_path(Citrus::RootPath());
die "Expected Citrus root $root, got $observed\n"
    unless $observed eq normalized_path($root);
print "Citrus ", Citrus::Signature(), " at ", Citrus::RootPath(), "\n";
require "$FindBin::Bin/test-wx-sqlite.pl";
