package Citrus::Utils::Panel::Portable;
use strict;
use warnings;
use Wx qw(:everything);
use Wx::Event qw(EVT_BUTTON);
use File::Spec;
use Cwd qw(abs_path);
use Citrus::Utils::Portable ();

sub new {
    my ($class, $parent) = @_;
    my $panel = Wx::Panel->new($parent);
    my $notebook = Wx::Notebook->new($panel, wxID_ANY);
    my $layout = Wx::BoxSizer->new(wxVERTICAL);
    $layout->Add($notebook, 1, wxEXPAND);
    $panel->SetSizer($layout);

    my $runtime = Citrus::Utils::Portable::root();
    my ($manage, $manage_layout) = page($notebook, 'Manage Installation');
    my $details = Wx::TextCtrl->new($manage, wxID_ANY, '', wxDefaultPosition,
        [540, 160], wxTE_MULTILINE | wxTE_READONLY);
    $manage_layout->Add($details, 1, wxEXPAND | wxALL, 12);
    my $verify = sub {
        my $perl = File::Spec->catfile($runtime, 'perl', 'bin', 'perl.exe');
        my $template = File::Spec->catfile($runtime, 'launcher-templates', 'citrusexec.exe');
        my $state = -f $perl && -f $template ? 'Ready' : 'Runtime files are missing';
        $details->ChangeValue(join "\n", Citrus::DistLongName(), "Perl $^V", "Wx $Wx::VERSION",
            "wxWidgets " . Wx::wxVERSION_STRING(), $runtime, $state);
    };
    action($manage, $manage_layout, 'Verify Runtime', $verify);
    $verify->();

    my ($dist, $dist_layout) = page($notebook, 'Create New Distribution');
    my $name = field($dist, $dist_layout, 'Distribution name', Citrus::DistLongName());
    my $splash = field($dist, $dist_layout, 'Custom splash image (optional)', '',
        ['PNG images (*.png)|*.png', wxFD_OPEN | wxFD_FILE_MUST_EXIST]);
    my $output = field($dist, $dist_layout, 'Output ZIP', '',
        ['ZIP archives (*.zip)|*.zip', wxFD_SAVE]);
    action($dist, $dist_layout, 'Create Distribution', sub {
        my $path = $output->GetValue;
        die "Choose an output filename ending in .zip\n" unless $path =~ /[.]zip\z/i;
        my $result = Citrus::Utils::Portable::distribution(
            $runtime, $path, $name->GetValue, $splash->GetValue);
        Wx::MessageBox("Created $result", 'Citrus Utilities', wxOK, $dist);
    });

    my ($exec, $exec_layout) = page($notebook, 'Create Dependent Executable');
    my $script = field($exec, $exec_layout, 'Source script inside this runtime perl folder', '',
        ['Perl scripts (*.pl)|*.pl', wxFD_OPEN | wxFD_FILE_MUST_EXIST]);
    my $exe = field($exec, $exec_layout, 'Executable name without .exe', '');
    my $gui = Wx::CheckBox->new($exec, wxID_ANY, 'GUI executable');
    $gui->SetValue(1);
    $exec_layout->Add($gui, 0, wxALL, 8);
    action($exec, $exec_layout, 'Create Executable', sub {
        my $source = abs_path($script->GetValue) or die "Choose a source script\n";
        my $entry = File::Spec->abs2rel($source, File::Spec->catdir($runtime, 'perl'));
        $entry =~ tr{\\}{/};
        my $result = Citrus::Utils::Portable::launcher($runtime, $entry, $exe->GetValue, $gui->GetValue);
        Wx::MessageBox("Created $result", 'Citrus Utilities', wxOK, $exec);
    });

    return $panel;
}

sub page {
    my ($notebook, $title) = @_;
    my $page = Wx::Panel->new($notebook);
    my $layout = Wx::BoxSizer->new(wxVERTICAL);
    $page->SetSizer($layout);
    $notebook->AddPage($page, $title);
    return ($page, $layout);
}

sub field {
    my ($page, $layout, $label, $value, $picker) = @_;
    $layout->Add(Wx::StaticText->new($page, wxID_ANY, $label), 0, wxLEFT | wxTOP, 8);
    my $row = Wx::BoxSizer->new(wxHORIZONTAL);
    my $input = Wx::TextCtrl->new($page, wxID_ANY, $value, wxDefaultPosition, [450, -1]);
    $row->Add($input, 1, wxEXPAND);
    if ($picker) {
        my $button = Wx::Button->new($page, wxID_ANY, 'Browse...');
        $row->Add($button, 0, wxLEFT, 8);
        EVT_BUTTON($page, $button, sub {
            my $dialog = Wx::FileDialog->new($page, $label, '', '', @$picker);
            $input->SetValue($dialog->GetPath) if $dialog->ShowModal == wxID_OK;
            $dialog->Destroy;
        });
    }
    $layout->Add($row, 0, wxEXPAND | wxLEFT | wxRIGHT | wxBOTTOM, 8);
    return $input;
}

sub action {
    my ($page, $layout, $label, $handler) = @_;
    my $button = Wx::Button->new($page, wxID_ANY, $label);
    $layout->Add($button, 0, wxALL, 8);
    EVT_BUTTON($page, $button, sub {
        my $busy = Wx::BusyCursor->new;
        eval { $handler->(); 1 } or Wx::MessageBox("$@", 'Citrus Utilities', wxOK | wxICON_ERROR, $page);
    });
}

1;
