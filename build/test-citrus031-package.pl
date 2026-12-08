use strict;
use warnings;
use Citrus;
use Citrus::Utils;
use Citrus::Constant qw(:citrusexec);
use Citrus::Utils::Executable;
use Citrus::Dist::Create;
use Wx;
use Wx::Event ();

$| = 1;
my $root = Citrus::RootPath();
my $script = "$root/temp-package-probe.pl";
open my $file, '>', $script or die "Write $script: $!";
print {$file} <<'PROBE';
use strict;
use warnings;
use Citrus;
use Wx;
use DBI;
my ($receipt) = @ARGV;
open my $fh, '>', $receipt or die "Write $receipt: $!";
print {$fh} join('|', Citrus::RootPath(), $^V, $Wx::VERSION, $DBI::VERSION), "\n";
close $fh or die "Close $receipt: $!";
PROBE
close $file or die "Close $script: $!";
for my $probe (
    ['package-probe-console.exe', CITRUS_APP_CONSOLE],
    ['package-probe.exe', CITRUS_APP_GUI],
) {
    my ($name, $mode) = @$probe;
    my $launcher = Citrus::Utils::Executable->new(
        appname => 'Citrus package probe',
        execname => $name,
        scriptpath => $script,
        flags => $mode | CITRUS_APP_CLEARENVIRONMENT,
    );
    $launcher->create_exec;
    print "Created ", $launcher->get_target_execpath, "\n";
}
unlink $script or die "Remove temporary script: $!";

my $app = Citrus031PackagingApp->new;
$app->MainLoop;
die "Distribution creation failed\n" unless $Citrus031PackagingApp::completed;

package Citrus031PackagingApp;
use base 'Wx::App';
our $completed;

sub OnInit {
    my ($app) = @_;
    my $frame = Wx::Frame->new(undef, -1, 'Citrus 031 packaging check');
    $app->SetTopWindow($frame);
    my $timer = Wx::Timer->new($frame, -1);
    $app->{timer} = $timer;
    Wx::Event::EVT_TIMER($frame, -1, sub {
        my $distribution = Citrus::Dist::Create->new(
            distname => 'CitrusArchiveProbe', longdistname => 'Citrus Archive Probe',
            signature => Citrus::Signature(), release => Citrus::Release(),
            makenewstyle => 1,
        );
        $completed = $distribution->create_distribution;
        print "Archive ", $distribution->outputfolder, '/', $distribution->outputfile, "\n";
        $frame->Close(1);
    });
    die "Could not start packaging timer\n" unless $timer->Start(100, 1);
    $frame->Show(1);
    return 1;
}
