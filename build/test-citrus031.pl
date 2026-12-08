use strict;
use warnings;
use File::Spec;
use Citrus;
use Wx qw(wxVERSION_STRING);
use Wx::Event ();
use DBI;
use DBD::SQLite;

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
print "Wx $Wx::VERSION, wxWidgets ", wxVERSION_STRING(), "\n";
print "DBI $DBI::VERSION, DBD::SQLite $DBD::SQLite::VERSION\n";

my $db = DBI->connect('dbi:SQLite:dbname=:memory:', '', '', { RaiseError => 1 });
$db->do('CREATE TABLE smoke (n INTEGER)');
$db->do('INSERT INTO smoke VALUES (31)');
die "SQLite result mismatch\n" unless $db->selectrow_array('SELECT n FROM smoke') == 31;
$db->disconnect;

{
    package Citrus031SmokeApp;
    use base 'Wx::App';

    my $timer;
    our $event_seen;

    sub OnInit {
        my ($app) = @_;
        my $frame = Wx::Frame->new(undef, -1, 'Citrus Perl 031 smoke test');
        $app->SetTopWindow($frame);
        $frame->Show(1);
        $timer = Wx::Timer->new($frame, -1);
        Wx::Event::EVT_TIMER($frame, -1, sub {
            $event_seen = 1;
            $frame->Close(1);
        });
        die "Could not start Wx timer\n" unless $timer->Start(100, 1);
        return 1;
    }
}

my $app = Citrus031SmokeApp->new;
$app->MainLoop;
die "Wx timer did not fire\n" unless $Citrus031SmokeApp::event_seen;
print "Citrus 031 loaded Wx, ran a GUI event loop, and queried SQLite.\n";
