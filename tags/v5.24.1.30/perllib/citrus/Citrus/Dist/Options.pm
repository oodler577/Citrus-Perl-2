#########################################################################################
# Package       Citrus::Dist::Options
# Description:  Get Command Options
# Created       Wed Mar 28 14:40:31 2012
# SVN Id        $Id: Options.pm 73 2012-10-03 02:53:37Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Options;

#########################################################################################

use strict;
use warnings;
use Getopt::Long;
use Citrus;

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    return $self;
}

sub parse_create_options {
    my $self = shift;   
    
    my $distname = '';
    my $releasenumber = 0;
    my $creatingcitrus = 0;
    my $showhelpandexit = 0;
    my $mingwpath    = '';
    
    my $optionresult = GetOptions (
        "distname|d|D=s"      => \$distname,
        "release|r|R=i"       => \$releasenumber,
        "force-allow-citrus"  => \$creatingcitrus,
        "help|h|H"            => \$showhelpandexit,
        "mingw|m|M=s"         => \$mingwpath,
    );
    
    _exit_create_usage(1) if !$optionresult;
    
    if($showhelpandexit) {
        _exit_create_usage(0);
    }
    
    if($distname) {
        $distname =~ s/perl$//i;
    }
    
    if(!$distname) {
        _exit_error('You must provide a distribution name.');
    }
    
    if(!$releasenumber) {
        _exit_error('You must provide a release number.');
    }
    
    if(( $distname =~ /^citrus$/i) && !$creatingcitrus ) {
        _exit_error(qq(You cannot use a distribution name of '$distname'. Please set a different distribution name));
    }
        
    if( (length($distname) < 4) || (length($distname) > 20 ) ) {
        _exit_error(q(You must provide a distribution name between 4 and 20 characters in length));
    }
    
    if($distname =~ /perl$/i) {
        $distname =~ s/perl$//;
    }
    
    if($distname =~ /[^A-Za-z0-9_\-]/) {
        _exit_error(q(Your distribution name can contain only A-Z a-z 0-9 - _ and must begin with a letter));
    }
    
    if($distname !~ /^[A-Za-z]/) {
        _exit_error(q(Your distribution name can contain only A-Z a-z 0-9 - _ and must begin with a letter));
    }
        
    if( $mingwpath )  {
        if( $^O !~ /^mswin/i ) {
            _exit_error(q(You can only include a MinGW compiler for MS Windows));
        }
        
        my $mingwsuffix = ( Citrus::Architecture() eq 'x64' ) ? 'mingw64' : 'mingw32';
        
        if(lc($mingwpath) eq 'local') {
            $mingwpath = Citrus::RootPath() . '/' . $mingwsuffix;
        }
        
        if( $mingwpath !~ /$mingwsuffix$/) {
            _exit_error(qq(The MinGW path must end in $mingwsuffix));
        }
        if( !-d $mingwpath ) {
            _exit_error(qq(The path $mingwpath does not appear to ba a valid directory));
        }
        my $gcc = qq($mingwpath/bin/gcc.exe);
        my $gccversion = qx($gcc -dumpversion);
        chomp $gccversion;
        if( $gccversion =~ /^\d+\.\d+\.\d+/) {
            my $buildversion = Citrus::GCCVersion();
            if( $gccversion ne $buildversion ) {
                 _exit_error(qq(The MinGW you specified has gcc version $gccversion but this Perl was built with $buildversion.));
            }
        }
    }
    
    return Citrus::Dist::Options::Opts->new(
        {
            distname => $distname,
            release  => $releasenumber,
            mingw    => $mingwpath,
        }
    );
}

sub _exit_create_usage {
    my ($exitval) = @_;
    $exitval ||= 0;
    my $output = q(
createperldist (c) 2011 - 2012 Mark Dootson

    create a perl distribution using Citrus Perl
    usage :
    createperldist -d <distname> -r <releasenumber> [ -w -h ]
    
    -d --distname    Your distribution name ( replaces 'Citrus' )
                     cannot contain spaces and must be between
                     4 and 20 chars in length
    -r --release     Your release number ( an integer )
    -h --help        Print this message and exit
);
    
    $output .= qq(    -m --mingw       Path to a mingw compiler tree to include
                     or specify 'local' to include a compiler tree
                     installed at .../CitrusPerl/../mingw32(64)\n) if $^O =~ /mswin/i;
    print $output;
    exit($exitval);
}

sub _exit_error {
    my $msg = shift;
    print qq(\nError : $msg\n);
    _exit_create_usage(1);
}

package Citrus::Dist::Options::Opts;
use strict;
use warnings;

sub new {
    my ($class, $opts) = @_;
    my $self = bless {}, $class;
    $self->{opts} = $opts;
    return $self;
}

sub distname { $_[0]->{opts}->{distname}; }
sub release { $_[0]->{opts}->{release}; }
sub mingw { $_[0]->{opts}->{mingw}; }


1;
