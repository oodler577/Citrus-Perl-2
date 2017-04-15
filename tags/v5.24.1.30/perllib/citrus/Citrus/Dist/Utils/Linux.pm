#########################################################################################
# Package       Citrus::Dist::Utils::Linux
# Description:  Citrus Helper
# Created       Thu Mar 29 13:00:04 2012
# SVN Id        $Id: Linux.pm 111 2012-10-06 22:53:50Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Utils::Linux;

#########################################################################################

use strict;
use warnings;
require Exporter;
use base qw( Exporter );
use Citrus::Dist::Utils::Constant qw( :matchpath );
use CP;

sub new {
    my $class = shift;
    my $self = bless {}, $class;
    $self->_init_self;
    return $self;
}

sub is_windows { 0 }
sub is_linux   { 1 }
sub is_osx     { 0 }

sub _init_self {
    my $self = shift;
    my $resroot = CP::GetPathInInc('auto/share/dist/Citrus/bin');
    $resroot =~ s/\/bin$//;
    $self->{_cp_resource_root} = $resroot;
}

sub get_resource_root { $_[0]->{_cp_resource_root} };

sub get_compress_dist_command_and_file {
    my $self = shift;
    $self->get_deflate_command_and_file( @_);
}

sub get_deflate_command_and_file {
    my( $self, $targetfilebase, $targets, $xpatterns, $quiet ) = @_;
    my $filename = qq(${targetfilebase}.tar.gz);
    my $command = $self->get_deflate_command($filename, $targets, $xpatterns, $quiet );
    return ( $command, $filename );
}

sub get_deflate_command {
    my( $self, $filename, $targets, $xpatterns, $quiet ) = @_;
    $targets   = [] unless defined($targets);
    $xpatterns = [] unless defined($xpatterns);
    $quiet     =  1 unless defined($quiet);
    
    my $options = ( $quiet ) ? '-c -z -f' : '-c -v -z -f';
    my $command = 'tar ';
    for my $pattern ( @$xpatterns ) {
        $command .= '--exclude="' . $pattern . '" ';
    }
    $command .= qq($options $filename );
    for my $target ( @$targets ) {
        $command .= $target . ' ';
    }
    return $command;  
}

sub get_zip_command {
    my( $self, $filename, $targets, $xpatterns, $quiet ) = @_;
    $targets   = [] unless defined($targets);
    $xpatterns = [] unless defined($xpatterns);
    $quiet     =  1 unless defined($quiet);
    
    my $options = ( $quiet ) ? '-qry' : '-ry';
    
    my $command = $self->get_resource_root . qq(/bin/citrusdefl $options $filename );
    
    for my $target ( @$targets ) {
        $command .= $target . ' ';
    }
    $command .= '-x ' if( @$xpatterns );
    for my $pattern ( @$xpatterns ) {
        $command .= $pattern . ' ';
    }    
    return $command;
}

sub get_unzip_command {
    my( $self, $filename, $quiet ) = @_;
    $quiet =  1 unless defined($quiet);
    my $options = ( $quiet ) ? '-qo' : '-o';
    my $command = $self->get_resource_root . qq(/bin/citrusinfl $options $filename );
    return $command;
}

sub create_usfx {
    my($self, $targetexe, $sourcezip) = @_;
    my $exestub = $self->get_sfx_stubpath;
    my $command = qq(cat $exestub $sourcezip > $targetexe);
    system($command) and die qq(Failed to create $targetexe);
    chmod(0755, $targetexe);
    return $targetexe;
}

sub get_sfx_stubpath {
    my $self = shift;
    return $self->get_resource_root . qq(/bin/usfxstub);
}

sub get_inflate_command {
    my( $self, $filename, $quiet ) = @_;
    $quiet     =  1 unless defined($quiet);
    my $options = ( $quiet ) ? '-x -z -f' : '-x -v -z -f';
    my $command = qq(tar $options $filename);
    return $command;
}

sub match_path {
    my( $self, $filepath, $searchpath) = @_;
    
    my $filemode = $self->_get_file_mode_flags( $filepath );
    return $filemode if $self->mode_has_flag($filemode, CITRUS_MATCHPATH_SYMLINK);
    return $filemode if $filemode == CITRUS_MATCHPATH_MISSING;
    my $binmode = $self->mode_has_flag($filemode, CITRUS_MATCHPATH_BINARY);
    
    if( $binmode && is_osx()
        && $self->osx_match_libpath( $filepath, $searchpath ) ){
        $filemode = $filemode|CITRUS_MATCHPATH_OSXTOOLS;
    }
    
    my $matchpath = quotemeta($searchpath);
    open my $fh, '<', $filepath or die qq(unable to open input file $filepath: $!);
    binmode $fh if $binmode;
    
    while (<$fh> ) {
        my $buffer = $_;
        if( $buffer =~ m[$matchpath] ) {
            $filemode = $filemode | CITRUS_MATCHPATH_FORWARD;
            last;
        }
    }
    close($fh);
    return $filemode;
}

sub replace_path {
    my( $self, $filepath, $searchpath, $replacepath ) = @_;
    
    my $filemode = $self->_get_file_mode_flags( $filepath );
    return $filemode if $self->mode_has_flag($filemode, CITRUS_MATCHPATH_SYMLINK);
    return $filemode if $filemode == CITRUS_MATCHPATH_MISSING;
    my $binmode = $self->mode_has_flag($filemode, CITRUS_MATCHPATH_BINARY);
        
    my $matchsearchpath = quotemeta($searchpath);
    
    # strings in binaries are null terminated
    # $matchkeeppath will stick part of the path
    # we want to keep (after the $searchpath part)
    # plus its terminating null into $1
    my $matchkeeppath = ( $binmode ) ? '([^\0]*\0)' : '()';
    
    # we need to pad out the $repacement to the original
    # size using nulls for binaries
    my $padlength = (length($searchpath) - length($replacepath));
    
    my $nullpadding = '';
    my $endpadding  = '';
    
    if( $binmode ) {
        if( $padlength > 0 ) {
            $nullpadding = qq(\0) x $padlength;
        } elsif( $padlength < 0 ) {
            $endpadding  = qq(\0) x abs($padlength);
        }
    }
    
    my $oldchmod = (stat($filepath))[2];
    my $newchmod = $oldchmod | 0220;
    chmod($newchmod, $filepath );
    my $tempfile = qq($filepath.cinst.bak);  
    rename( $filepath, $tempfile ) or die qq(could not rename $filepath : $!);
    
    open my $ifh, '<', $tempfile;
    open my $ofh, '>', $filepath;
    binmode($ifh) if $binmode;
    binmode($ofh) if $binmode;
    
    while ( <$ifh> ) {
        my $buffer = $_;
        if ( $buffer =~ s[$matchsearchpath$matchkeeppath$endpadding][$replacepath$1$nullpadding]g ) {
            $filemode = $filemode | CITRUS_MATCHPATH_FORWARD;
        }
        print $ofh $buffer;
    }
    
    unlink( $tempfile );
    close($ifh);
    close($ofh);
    chmod( $oldchmod, $filepath);
    return $filemode;
}

sub clear_winsymbols { return 1; }

sub get_local_tempdir {
    my $self = shift;
    my $topdir = Citrus::RootPath();
    my $tmp= "AAA";
    ++$tmp while -e qq($topdir/temp_$tmp);
    return qq($topdir/temp_$tmp);
}

1;
