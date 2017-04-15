#########################################################################################
# Package       CP::Application::Options
# Description:  Command Line Options
# Created       Thu Dec 08 12:31:26 2011
# svn id        $Id: Options.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Options;

#########################################################################################

use CP::Perl;
use Getopt::Long;
use CP::Constant qw( :log);
use CP::Language;

our %options = ();
our @optiontypes = ();
our @optionerrors;

my %standardoptions = (
    loglevel => 'loglevel:3',
    debug    => 'debug',
    verbose  => 'verbose'
);

my %appoptions = %{ CP::GetConfigValue('optionextra') };

foreach my $optionname (sort keys(%standardoptions )) {
    push(@optiontypes, ( $standardoptions{$optionname}, \$options{$optionname} ) );
}

foreach my $optionname (sort keys(%appoptions )) {
    if( exists $standardoptions{$optionname}) {
        croak qq(t('Option %s is a standard option and cannot be specified as an application option', $optionname));
    } else {
        push(@optiontypes, ( $appoptions{$optionname}, \$options{$optionname} ) );
    }
}

#-----------------------------------
# Get Options
# trapping warnings for later
# display in a gui
#-----------------------------------

$SIG{__WARN__} = sub {
    my $warning = shift;
    return if( CP::IsMac() && ($warning =~ /psn_\d_\d+/));
    push( @optionerrors, $warning  );
};

GetOptions( @optiontypes );

$SIG{__WARN__} = sub { warn("$_[0]") unless $_[0] =~ /is experimental/; };

#-----------------------------------

# setup logging & wx verbosity
{
    my $debug = GetCommandOption('debug');
    
    CP::SetDebug( $debug );
    my $loglevel = GetCommandOption('loglevel');
    if(defined($loglevel)) {
        $loglevel = 5 if $loglevel > 5;
        $loglevel = 1 if $loglevel < 1;
        CP::SetLogLevel($loglevel);
    }
    my $verbose = GetCommandOption('verbose');
    CP::SetVerbose($verbose) if(defined($verbose));
}

sub GetOptionErrors { @optionerrors };

sub GetCommandOption {
    my $optionname = shift;
    croak (t('Invalid option name "%s"', $optionname)) if not exists $options{$optionname};
    return $options{$optionname}
}

sub SetCommandOption {
    my ($optionname, $optionvalue) = @_;
    $options{$optionname} = $optionvalue;
    return $options{$optionname}
}

1;
