#########################################################################################
# Package       Citrus::Dist::Utils::MSW
# Description:  Citrus Helper
# Created       Thu Mar 29 13:01:58 2012
# SVN Id        $Id: MSW.pm 96 2012-10-06 14:37:25Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Utils::MSW;

#########################################################################################

use strict;
use warnings;
use Citrus::Dist::Utils::Linux;
use base qw( Citrus::Dist::Utils::Linux );
use Citrus;
use Citrus::Dist::Utils::Constant qw( :matchpath );
use CP::Language;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub is_windows { 1 }
sub is_linux   { 0 }
sub is_osx     { 0 }

sub get_deflate_command_and_file {
    my( $self, $targetfilebase, $targets, $xpatterns, $quiet ) = @_;    
    my $filename = qq(${targetfilebase}.7z);
    my $command = $self->get_deflate_command($filename, $targets, $xpatterns, $quiet );
    return ( $command, $filename );
}

sub get_zip_command {
    my( $self, $filename, $targets, $xpatterns, $quiet ) = @_;
    $targets   = [] unless defined($targets);
    $xpatterns = [] unless defined($xpatterns);
    $quiet     =  1 unless defined($quiet);
    
    my $options = ( $quiet ) ? '-qr' : '-r';
    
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

sub get_deflate_command {
    my( $self, $filename, $targets, $xpatterns, $quiet ) = @_;
    $targets   = [] unless defined($targets);
    $xpatterns = [] unless defined($xpatterns);
    $quiet     =  1 unless defined($quiet);
    
    my $options = 'a -t7z -y -mx=9 -mfb=64 -md=64m -ms=on';
    $options .= ' -bso0 -bsp0' if( $quiet );
    my $command = $self->get_resource_root . qq(/bin/citrus7 $options $filename );
    
    for my $target ( @$targets ) {
        $command .= $target . ' ';
    }
    
    for my $pattern ( @$xpatterns ) {
        $command .= '-rx!' . $pattern;
    }    
    return $command;
}

sub get_inflate_command {
    my( $self, $filename, $quiet ) = @_;
    $quiet =  1 unless defined($quiet);
    # no quiet for 7z deflate
    my $options = 'x -y';
    my $command = $self->get_resource_root . qq(/bin/citrus7 $options $filename);
    return $command;
}

sub create_usfx {
    my($self, $targetexe, $sourcezip) = @_;
    my $exestub = $self->get_sfx_stubpath;
    $exestub =~ s/\//\\/g;    
    $targetexe .= '.exe' if $targetexe !~ /\.exe$/i;
    $targetexe =~ s/\//\\/g;
    $sourcezip =~ s/\//\\/g;
    my $command = qq(copy /B $exestub + /B $sourcezip $targetexe);
    system($command) and die qq(Failed to create $targetexe);
    chmod(0775, $targetexe);
    return $targetexe;
}

sub get_sfx_stubpath {
    my $self = shift;
    return $self->get_resource_root . qq(/bin/usfxstub.exe);
}

sub match_path {
    my( $self, $filepath, $searchpath) = @_;
    
    my $filemode = $self->_get_file_mode_flags( $filepath );
    return $filemode if $self->mode_has_flag($filemode, CITRUS_MATCHPATH_SYMLINK);
    return $filemode if $filemode == CITRUS_MATCHPATH_MISSING;
    my $binmode = $self->mode_has_flag($filemode, CITRUS_MATCHPATH_BINARY);

    my @pathparts = map { quotemeta } split(/[\\\/]/, $searchpath);
    
    # match separator '/';
    my $matchpathfowd = join '/', @pathparts;
    # match separator '\';
    my $matchpathback = join qq(\\\\), @pathparts;
    # make match double seps in literals '\\';
    my $matchpathdble = join qq(\\\\\\\\), @pathparts;
        
    open my $fh, '<', $filepath or die qq(unable to open input file $filepath: $!);
    binmode $fh if $binmode;
    
    while (<$fh> ) {
        my $buffer = $_;
        if( $buffer =~ m[$matchpathfowd]i ) {
            $filemode = $filemode | CITRUS_MATCHPATH_FORWARD;
        }
        if( $buffer =~ m[$matchpathback]i ) {
            $filemode = $filemode | CITRUS_MATCHPATH_BACK;
        }
        if( $buffer =~ m[$matchpathdble]i ) {
            $filemode = $filemode | CITRUS_MATCHPATH_DOUBLE;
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
    
    my $replacepathback = $replacepath;
    $replacepathback =~ s/\//\\/g;
    my $replacepathfowd = $replacepathback;
    $replacepathfowd =~ s/\\/\//g;
    my $replacepathdble = $replacepathfowd;
    $replacepathdble =~ s/\//\\\\/g;
    
    my @pathparts = map { quotemeta } split(/[\\\/]/, $searchpath);
    
    # match separator '/';
    my $matchpathfowd = join '/', @pathparts;
    # match separator '\';
    my $matchpathback = join qq(\\\\), @pathparts;
    # make match double seps in literals '\\';
    my $matchpathdble = join qq(\\\\\\\\), @pathparts;
    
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
    chmod( $newchmod, $filepath );
    my $tempfile = qq($filepath.cinst.bak);
    rename( $filepath, $tempfile ) or die qq(could not rename $filepath : $!);
    
    open my $ifh, '<', $tempfile;
    open my $ofh, '>', $filepath;
    binmode($ifh) if $binmode;
    binmode($ofh) if $binmode;
    
    while(<$ifh>) {
        my $buffer = $_;
        # match forward
        if( $buffer =~ s[$matchpathfowd$matchkeeppath$endpadding][$replacepathfowd$1$nullpadding]ig ) {
            $filemode = $filemode | CITRUS_MATCHPATH_FORWARD;
        }
        # match backward
        if( $buffer =~ s[$matchpathback$matchkeeppath$endpadding][$replacepathback$1$nullpadding]ig ) {
            $filemode = $filemode | CITRUS_MATCHPATH_BACK;
        }
        # match doubleback
        if( $buffer =~ s[$matchpathdble$matchkeeppath$endpadding][$replacepathdble$1$nullpadding]ig ) {
            $filemode = $filemode | CITRUS_MATCHPATH_DOUBLE;
        }      
        print $ofh $buffer;
    }
    
    close($ofh);
    close($ifh);
    unlink( $tempfile );
    chmod( $oldchmod, $filepath);
    if ( -e $tempfile ) {
        # we'll need to do a delete on reboot
        require Win32API::File;
        my $delflags = &Win32API::File::MOVEFILE_DELAY_UNTIL_REBOOT;
        Win32API::File::MoveFileEx( $tempfile, [], $delflags );
        $filemode = $filemode | CITRUS_MATCHPATH_DELREBOOT;
    }
    return $filemode;
}

sub clear_winsymbols {
    my ( $self, $basedir ) = @_;
    
    my $success = 1;
    
    my @files = CP::SlurpDirectory($basedir, sub {
        my( $filename, $dirpath ) = @_;
        my $checkfile = qq($dirpath/$filename);
        return 1 if -d $checkfile;
        
        return ( $checkfile =~ /\.(pdb|dll\.[A-Z]{3})$/);
    }   );
    
    my $filecount = scalar @files;
    
    if($filecount) {
        my @failures = ();
        for my $filepart ( @files ) {
            my $rempath = qq($basedir/$filepart);
            chmod(0777, $rempath);
            unlink( $rempath );
            if( -e $rempath ) {
                $success = 0;
                CP::LogWarning(t('Could not remove renamed file %s', $filepart));
            }
        }
    }
    
    return $success;
}

1;
