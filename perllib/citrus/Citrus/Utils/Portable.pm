package Citrus::Utils::Portable;
use strict;
use warnings;
use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Copy qw(copy);
use File::Find qw(find);
use File::Path qw(make_path);
use File::Spec;
use File::Temp qw(tempdir tempfile);

sub root {
    return abs_path(File::Spec->catdir(dirname($^X), '..', '..'));
}

sub runtime_name {
    my $path = File::Spec->catfile(root(), 'distribution-name.txt');
    return 'Citrus Perl 2' unless open my $file, '<', $path;
    my $name = <$file> // '';
    $name =~ s/[\r\n]+\z//;
    return length($name) ? $name : 'Citrus Perl 2';
}

sub launcher {
    my ($runtime, $entry, $name, $gui) = @_;
    die "Use a launcher name containing only letters, digits, hyphens or underscores\n"
        unless $name =~ /\A[A-Za-z0-9_-]+\z/;
    die "The script must be inside the runtime's perl folder and have a portable relative path\n"
        unless $entry =~ m{\A(?:[A-Za-z0-9_-]+(?:[.][A-Za-z0-9_-]+)*/)*[A-Za-z0-9_-]+[.]pl\z};
    die "Script does not exist: $entry\n"
        unless -f File::Spec->catfile($runtime, 'perl', split m{/}, $entry);
    my $target = File::Spec->catfile($runtime, 'perl', 'bin', "$name.exe");
    die "Launcher already exists: $target\n" if -e $target;
    my $template = File::Spec->catfile($runtime, 'launcher-templates', 'citrusexec.exe');
    open my $file, '<:raw', $template or die "Read $template: $!\n";
    my $exe = do { local $/; <$file> };
    close $file or die "Close $template: $!\n";
    my $pe = length($exe) >= 64 ? unpack('V', substr($exe, 60, 4)) : 0;
    die "Expected a Windows x64 Citrus launcher template\n"
        unless $pe >= 64 && length($exe) >= $pe + 94
            && substr($exe, $pe, 6) eq "PE\0\0\x64\x86"
            && unpack('v', substr($exe, $pe + 24, 2)) == 0x20b;
    substr($exe, $pe + 92, 2) = pack('v', $gui ? 2 : 3);
    for my $field (
        ['CITRUSRELATIVESCRIPT' x 6, "/$entry"],
        ['CITRUSRUNTIMEFLAGS' x 2, $gui ? '14' : '12'],
    ) {
        my ($marker, $value) = @$field;
        my $offset = index($exe, "$marker\0");
        die "Launcher template or script path does not fit the launcher fields\n"
            if $offset < 0 || index($exe, "$marker\0", $offset + 1) >= 0 || length($value) > length($marker);
        substr($exe, $offset, length($marker)) = pack('a' . length($marker), $value);
    }
    my ($out, $temp) = tempfile('.launcher-XXXXXXXX', DIR => dirname($target), UNLINK => 1);
    binmode $out, ':raw' or die "Set binary output mode: $!\n";
    print {$out} $exe or die "Write $target: $!\n";
    close $out or die "Close $target: $!\n";
    die "Launcher already exists: $target\n" if -e $target;
    rename $temp, $target or die "Publish $target: $!\n";
    return $target;
}

sub distribution {
    my ($runtime, $destination, $name, $splash) = @_;
    die "Use a distribution name made of letters, digits, spaces, underscores or hyphens\n"
        unless $name =~ /\A[A-Za-z0-9](?:[A-Za-z0-9 _-]{0,62}[A-Za-z0-9])?\z/;
    my $output_dir = abs_path(dirname($destination)) or die "The output directory must exist\n";
    my $relative = File::Spec->abs2rel($output_dir, $runtime);
    die "Choose an output directory outside Citrus Perl\n"
        unless File::Spec->file_name_is_absolute($relative) || $relative =~ m{\A[.][.](?:[\\/]|$)};
    die "Output already exists: $destination\n" if -e $destination;
    my $work = tempdir('.citrus-dist-XXXXXXXX', DIR => $output_dir, CLEANUP => 1);
    my $new_root = File::Spec->catdir($work, $name);
    for my $folder (qw(perl licenses launcher-templates)) {
        my $source = File::Spec->catdir($runtime, $folder);
        die "Missing runtime folder: $source\n" unless -d $source;
        find({no_chdir => 1, wanted => sub {
            my $file = $File::Find::name;
            my $target = File::Spec->catfile($new_root, $folder, File::Spec->abs2rel($file, $source));
            die "Cannot copy symbolic link: $file\n" if -l $file;
            if (-d $file) {
                make_path($target);
            } else {
                copy($file, $target) or die "Copy $file: $!\n";
            }
        }}, $source);
    }
    if (length $splash) {
        my $target = File::Spec->catfile($new_root, 'perl', 'vendor', 'lib',
            qw(auto share dist Citrus app res image citrussplash.png));
        copy($splash, $target) or die "Copy splash image: $!\n";
    }
    my $name_file = File::Spec->catfile($new_root, 'distribution-name.txt');
    open my $file, '>', $name_file or die "Write $name_file: $!\n";
    print {$file} "$name\n" or die "Write $name_file: $!\n";
    close $file or die "Close $name_file: $!\n";
    my $zip = File::Spec->catfile($work, 'distribution.zip');
    my $tar = File::Spec->catfile($ENV{SystemRoot}, 'System32', 'tar.exe');
    system { $tar } $tar, '-a', '-cf', $zip, '-C', $work, $name;
    die "Windows tar could not make the ZIP (status $?)\n" if $?;
    die "Output already exists: $destination\n" if -e $destination;
    rename $zip, $destination or die "Publish $destination: $!\n";
    return $destination;
}

1;
