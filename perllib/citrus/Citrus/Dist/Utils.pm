#########################################################################################
# Package       Citrus::Dist::Utils
# Description:  Distribution Utilities
# Created       Wed Mar 28 21:16:27 2012
# SVN Id        $Id: Utils.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

BEGIN {
    package Citrus::Dist::Utils;
    our $basename = ( $^O  =~ /^mswin/i )
        ? 'Citrus::Dist::Utils::MSW'
        : ( $^O  =~ /^darwin/i )
            ? 'Citrus::Dist::Utils::OSX'
            : 'Citrus::Dist::Utils::Linux';
    
}

package Citrus::Dist::Utils;

#########################################################################################

use CP::Perl;
use Citrus;
use CP;
our $basename;
$basename->require or die $!;
use base $basename;
use Citrus::Dist::Utils::Constant qw( :matchpath );

our $VERSION = '0.02';

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub map_tree {
    my ($self, $root, $subdirs) = @_;
    my @files = ();
    $root =~ s/\\/\//g;
    # allow passing in of single root directory
    
    if( !$subdirs ) {
        my @pathparts = split(/[\\\/]/, $root );
        $subdirs = [ pop(@pathparts) ];
        $root = join('/', ( grep { defined $_ } @pathparts ) );
        if( !$self->is_windows ) {
            $root =~ s[^([^/])][/$1];
        }
    }
    
    for my $subdir ( @$subdirs ) {
        next if !-d qq($root/$subdir);
        my @subfiles = CP::SlurpDirectory(
            qq($root/$subdir),
            sub {
                my ( $filename, $directory  ) = @_;
                my $filepath = qq($directory/$filename);
                return 1 if -d $filepath;
                return ( $filename =~ /(\.DS_Store|\.cinst\.bak)$/ ) ? 0 : 1;
            },
            1
        );
        push ( @files, qq($subdir/$_) ) for ( @subfiles );
    }

    my @sorted = sort { $a cmp $b } @files;
    
    return \@sorted;
}

sub mode_has_flag {
    my ($self, $mode, $flag) = @_;
    return ( ( $mode & $flag ) == $flag )  ? 1 : 0;
}

sub _get_file_mode_flags {
    my ( $self, $filepath ) = @_;
    my $filemode = CITRUS_MATCHPATH_MISSING;
    if( -f $filepath ) {
        if( -l $filepath ) {
            $filemode = CITRUS_MATCHPATH_SYMLINK;
        } elsif( $filepath =~ /\.(pc|pl|pm|ph|bs|ix|al|t|txt)$/i) {
            $filemode = CITRUS_MATCHPATH_TEXT;
        } elsif( $filepath =~ /\.(exe|dylib|dll|bundle|so)([\.0-9]*)$/i) {
            $filemode = CITRUS_MATCHPATH_BINARY;
        } else {
            $filemode = ( -T $filepath ) ? CITRUS_MATCHPATH_TEXT : CITRUS_MATCHPATH_BINARY;
        }
    } 
    return $filemode;
}

1;
