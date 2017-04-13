#########################################################################################
# Package       Citrus::Dist::Utils::OSX
# Description:  Citrus Helper
# Created       Thu Mar 29 13:04:28 2012
# SVN Id        $Id: OSX.pm 189 2013-04-04 15:36:57Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Utils::OSX;

#########################################################################################

use strict;
use warnings;
use Citrus::Dist::Utils::Linux;
use base qw( Citrus::Dist::Utils::Linux );
use Citrus;
use Citrus::Dist::Utils::Constant qw( :matchpath );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub is_windows { 0 }
sub is_linux   { 0 }
sub is_osx     { 1 }

sub match_path {
    my( $self, $filepath, $searchpath) = @_;
    
    my $filemode = $self->_get_file_mode_flags( $filepath );
    return $filemode if $self->mode_has_flag($filemode, CITRUS_MATCHPATH_SYMLINK);
    return $filemode if $filemode == CITRUS_MATCHPATH_MISSING;
    my $binmode = $self->mode_has_flag($filemode, CITRUS_MATCHPATH_BINARY);
    
    if( $binmode && $self->osx_match_libpath( $filepath, $searchpath ) ){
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
        
    if( $binmode && $self->osx_replace_libpath( $filepath, $searchpath, $replacepath ) ){
        $filemode = $filemode|CITRUS_MATCHPATH_OSXTOOLS;
    }
        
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

sub osx_match_libpath {
    my( $self, $filepath, $matchpath ) = @_;
    
    die qq($filepath not found\n) if !-f $filepath;
    
    my $keepmode = (stat $filepath)[2];
    chmod(0755, $filepath);
    
    my $command = qq(otool -LX \"$filepath\");
    my $output = qx($command);
    my @outlines = split(/\n/, $output);
        
    my $returnval = 0;
    my @changes = ();
    my %changesseen = ();
    for my $line( @outlines ) {
        chomp($line);
        if($line =~ /\Q$matchpath\E/) {            
            $returnval ++;
        }
    }
    
    # check if the id is present
    {
        $command = qq(otool -DX \"$filepath\");
        $output = qx($command);
        if($output) {
            chomp($output);
            if($output =~ /\Q$matchpath\E/) {            
                $returnval ++;
            }
        }
    }
    
    return $returnval;
}

sub osx_replace_libpath {
    my( $self, $filepath, $searchpath, $replacepath ) = @_;
    
    die qq($filepath not found\n) if !-f $filepath;
    
    my $keepmode = (stat $filepath)[2];
    chmod(0755, $filepath);
    
    my $command = qq(otool -LX \"$filepath\");
    my $output = qx($command);
    my @outlines = split(/\n/, $output);
    
    my $returnval = 0;
    
    my @changes = ();
    my %changesseen = ();
    for my $line( @outlines ) {
        chomp($line);
        if($line =~ /\Q$searchpath\E/) {            
            $line =~ s/^\s+//;
            my($usepart, @discard ) = split(/\s+/, $line);
            $returnval ++;
            next if exists($changesseen{$usepart});
            $changesseen{$usepart} = 1;
            my $replname = $usepart;
            $replname =~ s/\Q$searchpath\E/$replacepath/g;
            push(@changes, [ $usepart, $replname ] );
        }
    }
    
    for my $change ( @changes ) {
        if( $self->get_macosx_dumpi386 ) {
            my $tempfile = $filepath . '.bak';
            system(qq(lipo \"$filepath\" -remove i386 -output \"$tempfile\"));# and die qq(failed to remove i386 architecture from $filepath);
            system(qq(cp \"$tempfile\" \"$filepath\"));# and die qq(failed to restore $filepath after lipo);
            unlink $tempfile;
        }
        
        my $changecommand = qq(install_name_tool -change \"$change->[0]\" \"$change->[1]\" \"$filepath\");
        system($changecommand) and die qq(Failed to replace dependency $change->[0] with $change->[1] in $filepath);
    }
    
    # change the id if it is present
    {
        $command = qq(otool -DX \"$filepath\");
        $output = qx($command);
        if($output) {
            chomp($output);
            if($output =~ /\Q$searchpath\E/) {            
                $output =~ s/^\s+//;
                my($usepart, @discard ) = split(/\s+/, $output);
                my $replname = $usepart;
                $replname =~ s/\Q$searchpath\E/$replacepath/g;
                my $changecommand = qq(install_name_tool -id \"$replname\" \"$filepath\");
                system($changecommand) and die qq(Failed to update ID for $filepath);
            }
        }
    }
    
    return $returnval;
}

sub get_macosxsdk {
    my $self = shift;
    my $osxsdk = undef;
    
    my @sdklist = qw( 15 14 13 12 11 10 9 8 7 6 );
    
    unshift( @sdklist, qw( 4u 5 6 ) ) if( Citrus::Architecture() eq 'u32' );
    
    for my $sdkversion( @sdklist ) {
    
        my $sdk1 = qq(/Developer/SDKs/MacOSX10.${sdkversion}.sdk);
        my $sdk2 = qq(/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.${sdkversion}.sdk);
        my $tempsdk = ( -d $sdk2 ) ? $sdk2 : $sdk1;
        if( -d $tempsdk ) {
            $osxsdk = $tempsdk;
            last;
        }
    }
    
    return $osxsdk;
}

sub get_macosx_dumpi386 {
    my $self = shift;
    return $self->{_osxdumpi386} if defined($self->{_osxdumpi386});
    my $uver = qx(uname -r);
    my $arch = qx(arch);
    $self->{_osxdumpi386} = (( $uver =~ /^8/ && $arch =~ /^ppc/)) ? 1 : 0;
    return $self->{_osxdumpi386}
}

sub osx_dump_i386 {
    my($self, $filepath) = @_;
    my $oldchmod = (stat($filepath))[2];
    my $newchmod = $oldchmod | 0220;
    chmod($newchmod, $filepath );
    my $tempfile = qq($filepath.cinst.bak);  
    rename( $filepath, $tempfile ) or die qq(could not rename $filepath : $!);
    
    open my $ifh, '<', $tempfile;
    open my $ofh, '>', $filepath;
    
    while ( <$ifh> ) {
        my $buffer = $_;
        $buffer =~ s/\s*-arch i386\s*/ /g;
        print $ofh $buffer;
    }
    
    unlink( $tempfile );
    close($ifh);
    close($ofh);
    chmod( $oldchmod, $filepath);
}

sub get_compress_dist_command_and_file {
    my( $self, $targetfilebase, $targets, $xpatterns, $quiet, $distname ) = @_;
    my $filename = qq(${targetfilebase}.dmg);
    my $command = qq(hdiutil create -srcfolder ../temp -volname "$distname" -ov $filename);
    return ( $command, $filename );
}

1;
