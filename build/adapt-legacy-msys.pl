# Adapt a disposable checkout of v5.24.1.30 to current MSYS2 Perl.
use strict;
use warnings;

die "Run from the staged historical checkout under MSYS2\n"
    unless ($ENV{MSYSTEM} // '') eq 'MSYS' && ($^O eq 'msys' || $^O eq 'cygwin');

my $build = 'perllib/build/CM/Build';
for my $file ("$build.pm", "$build/RAW.pm", "$build/MSYS.pm", 'perllib/cpframework/CP/Constant.pm') {
    open my $input, '<:raw', $file or die "Read $file: $!";
    my $content = do { local $/; <$input> };
    close $input or die "Close $file: $!";
    my $changed;
    if ($file =~ m{/MSYS\.pm$}) {
        $changed = $content =~ s/\$\^O ne 'msys'/\$^O ne 'msys' \&\& \$^O ne 'cygwin'/;
    } elsif ($file =~ m{/Constant\.pm$}) {
        $changed = $content =~ s/CP_MSYS    => !!\( \$\^O eq 'msys' \)/CP_MSYS    => !!( \$^O eq 'msys' || ( \$^O eq 'cygwin' \&\& (\$ENV{MSYSTEM} || '') eq 'MSYS' ) )/;
    } else {
        $changed = $content =~ s{/msys/i}{/msys|cygwin/i};
    }
    die "Expected one historical MSYS check in $file\n" unless $changed;
    open my $output, '>:raw', $file or die "Write $file: $!";
    print {$output} $content or die "Write $file: $!";
    close $output or die "Close $file: $!";
}
