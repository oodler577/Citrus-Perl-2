use strict;
use warnings;
use File::Temp ();
use Wx qw(wxVERSION_STRING);
use Wx::Event ();
use DBI;
use DBD::SQLite;

print "Wx $Wx::VERSION, wxWidgets ", wxVERSION_STRING(), "\n";
print "DBI $DBI::VERSION, DBD::SQLite $DBD::SQLite::VERSION\n";

my $tmp = File::Temp->newdir;
my $database = "$tmp/smoke.sqlite";
my $db = DBI->connect("dbi:SQLite:dbname=$database", '', '', { RaiseError => 1 });
$db->do('CREATE TABLE smoke (n INTEGER)');
$db->do('INSERT INTO smoke VALUES (31)');
$db->disconnect;
$db = DBI->connect("dbi:SQLite:dbname=$database", '', '', { RaiseError => 1 });
die "SQLite result mismatch\n" unless $db->selectrow_array('SELECT n FROM smoke') == 31;
$db->disconnect;

{
    package WxSqliteSmokeApp;
    use base 'Wx::App';

    my $timer;
    our $event_seen;

    sub OnInit {
        my ($app) = @_;
        my $frame = Wx::Frame->new(undef, -1, 'wxPerl and SQLite smoke test');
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

my $app = WxSqliteSmokeApp->new;
$app->MainLoop;
die "Wx timer did not fire\n" unless $WxSqliteSmokeApp::event_seen;
print "Loaded Wx, ran a GUI event loop, and queried SQLite.\n";

1;
