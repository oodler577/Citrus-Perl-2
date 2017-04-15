@rem = '--*-Perl-*--
@echo off
CITRUS_PERL_ROOT -x -S %0 %*
if NOT "%COMSPEC%" == "%SystemRoot%\system32\cmd.exe" goto endofperl
if %errorlevel% == 9009 echo You do not have Perl in your PATH.
if errorlevel 1 goto script_failed_so_exit_with_non_zero_val 2>nul
goto endofperl
@rem ';
#!perl
#line 10
use strict;
use warnings;
use Config;

my $dll = $ARGV[0];
my $def = $dll;
my $lib = $dll;

$def =~ s/dll$/def/i;
$lib =~ s/dll$/a/i;

$lib = ( $lib =~ /^lib/i ) ? $lib : 'lib' . $lib;

my $gendefparams;

if(($Config{ptrsize} == 4) && ($ENV{PROCESSOR_IDENTIFIER} =~ /amd64/i)) {
    $gendefparams = '-r -a';
} else {
    $gendefparams = '-a';
}

my $command = qq(gendef $gendefparams $dll);
system($command) && die qq($command failed $!);
$command = qq(dlltool --kill-at --input-def $def --output-lib $lib);
system($command) && die qq($command failed $!);


1;

__END__
:endofperl
