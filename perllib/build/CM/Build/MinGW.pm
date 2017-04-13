#########################################################################################
# Package       CM::Build::MinGW
# Description:  Package Description
# Created       Tue Jul 26 04:38:14 2011
# SVN Id        $Id: MinGW.pm 193 2013-05-19 04:18:51Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::MinGW;

#########################################################################################

use strict;
use warnings;
use CP::Class;
use base qw( CP::Class );
use File::Copy;
use File::Copy::Recursive;
use CP;

__PACKAGE__->create_accessors( qw(
    mainzip mingwarch headname mingwversion mingwhost
    mingwrelease hostinclude hostlibrary gccversion hostbin perlbin
));

sub new {
    my $class = shift;
    my $params = shift;
    $params->{gccversion} ||= '4.9.3';
    my $self = $class->SUPER::new( $params );
    return $self;
}

sub install_openssl {
    my($self, $trunkroot, $targetroot, $perlroot) = @_;
    my $machinearch =  ( $self->headname eq 'mingw32' ) ? 'x86' : 'x64';
        
    my $sourcelibfolder = qq($trunkroot/libs/msw/${machinearch}/lib);
    my $sourceincfolder = qq($trunkroot/libs/msw/${machinearch}/include);
    my $tgtheaderfolder = $targetroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtlibfolder    = $targetroot . '/' .  $self->headname . '/' . $self->hostlibrary;
    my $tgtextraheaderfolder = $trunkroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtextralibfolder    = $trunkroot . '/' .  $self->headname . '/' . $self->hostlibrary; 
    
    my $sourceexec = qq($trunkroot/libs/msw/${machinearch}/bin/openssl.exe);
    my $targetexec = qq($perlroot/bin/openssl.exe);
    
    {
        my $headersrc = qq($sourceincfolder/openssl);
        my $headertgt = qq($tgtheaderfolder/openssl);
        CP::PurgeDirectory($headertgt);
        File::Copy::Recursive::dircopy($headersrc, $headertgt);
        $headertgt = qq($tgtextraheaderfolder/openssl);
        CP::PurgeDirectory($headertgt);
        File::Copy::Recursive::dircopy($headersrc, $headertgt);
    }
    
    for my $libfile ( qw( libcrypto.a libeay32.a libssl.a libssleay32.a ) ) {
        my $src = qq($sourcelibfolder/$libfile);
        my $tgt = qq($tgtlibfolder/$libfile);
        print qq(Installing $libfile\n);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $libfile);
        $tgt = qq($tgtextralibfolder/$libfile);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $libfile);
    }
    
    {
        File::Copy::copy($sourceexec, $targetexec ) or die qq(Failed to install openssl.exe);
        system(qq(strip $targetexec)) && die q(Failed to strip openssl.exe);
    }
}

sub install_perlbin {
    my($self, $trunkroot, $targetroot, $perlroot) = @_;
    
    for my $libfile ( @{ $self->perlbin } ) {
        my $sourcelib = $targetroot . '/' .  $self->headname . '/' . $libfile;   
        my $targetfolder = qq($perlroot/bin);
    
        {
            my @folderparts = split(/[\\\/]/, $targetfolder);
            my $makefolder = shift( @folderparts );
            while (my $fpart = shift( @folderparts )) {
                $makefolder .= qq(/$fpart);
                mkdir($makefolder, 0777) if !-d $makefolder;
            }
        }
    
        my $targetlib = qq($perlroot/bin/$libfile);

        if(-f $targetlib ) {
            unlink( $targetlib );
            
        }
        
        print qq(Installing $libfile\n);
        File::Copy::copy($sourcelib, $targetlib ) or die qq(Failed to install $libfile);
    }
}

sub install_db {
    my($self, $trunkroot, $targetroot, $perlroot) = @_;
    my $machinearch =  ( $self->headname eq 'mingw32' ) ? 'x86' : 'x64';
    my $sourcelibfolder = qq($trunkroot/libs/msw/${machinearch}/lib);
    my $sourceincfolder = qq($trunkroot/libs/msw/${machinearch}/include);
    my $tgtheaderfolder = $targetroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtlibfolder    = $targetroot . '/' .  $self->headname . '/' . $self->hostlibrary;
    
    for my $headerfile ( qw( db.h) ) {
        my $src = qq($sourceincfolder/$headerfile);
        my $tgt = qq($tgtheaderfolder/$headerfile);
        print qq(Installing $headerfile\n);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $headerfile);
    }
   
    for my $libfile ( qw( libdb.a ) ) {
        my $src = qq($sourcelibfolder/$libfile);
        my $tgt = qq($tgtlibfolder/$libfile);
        print qq(Installing $libfile\n);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $libfile);
    }
}

sub uninstall_db {
    my($self, $trunkroot, $targetroot) = @_;
    my $machinearch =  ( $self->headname eq 'mingw32' ) ? 'x86' : 'x64';
   
    my $tgtheaderfolder = $targetroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtlibfolder    = $targetroot . '/' .  $self->headname . '/' . $self->hostlibrary;
    
    for my $headerfile ( qw( db.h) ) {
      
        my $tgt = qq($tgtheaderfolder/$headerfile);
        print qq(Removing $headerfile\n);
        unlink($tgt);
        
    }
   
    for my $libfile ( qw( libdb.a ) ) {
       
        my $tgt = qq($tgtlibfolder/$libfile);
        print qq(Removing  $libfile\n);
        unlink($tgt);
    }
}

sub install_lzma {
    my($self, $trunkroot, $targetroot, $perlroot) = @_;
    my $machinearch =  ( $self->headname eq 'mingw32' ) ? 'x86' : 'x64';
    my $sourcelibfolder = qq($trunkroot/libs/msw/${machinearch}/lib);
    my $sourceincfolder = qq($trunkroot/libs/msw/${machinearch}/include);
    my $tgtheaderfolder = $targetroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtlibfolder    = $targetroot . '/' .  $self->headname . '/' . $self->hostlibrary;
    
    for my $headerfile ( qw( lzma.h) ) {
        my $src = qq($sourceincfolder/$headerfile);
        my $tgt = qq($tgtheaderfolder/$headerfile);
        print qq(Installing $headerfile\n);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $headerfile);
    }
    
    for my $headerdir ( qw( lzma ) ) {
        my $src = qq($sourceincfolder/$headerdir);
        my $tgt = qq($tgtheaderfolder/$headerdir);
        print qq(Installing directory $headerdir\n);
        CP::PurgeDirectory($tgt);
        File::Copy::Recursive::dircopy($src, $tgt);
    }
   
    for my $libfile ( qw( liblzma.a ) ) {
        my $src = qq($sourcelibfolder/$libfile);
        my $tgt = qq($tgtlibfolder/$libfile);
        print qq(Installing $libfile\n);
        unlink($tgt);
        File::Copy::copy($src, $tgt ) or die qq(Failed to install $libfile);
    }
}

sub uninstall_lzma {
    my($self, $trunkroot, $targetroot) = @_;
    my $machinearch =  ( $self->headname eq 'mingw32' ) ? 'x86' : 'x64';
   
    my $tgtheaderfolder = $targetroot . '/' .  $self->headname . '/' . $self->hostinclude;
    my $tgtlibfolder    = $targetroot . '/' .  $self->headname . '/' . $self->hostlibrary;
    
    for my $headerfile ( qw( lzma.h) ) {
      
        my $tgt = qq($tgtheaderfolder/$headerfile);
        print qq(Removing $headerfile\n);
        unlink($tgt);
        
    }
    
    for my $headerdir ( qw( lzma ) ) {
        my $tgt = qq($tgtheaderfolder/$headerdir);
        print qq(Removing directory $headerdir\n);
        CP::PurgeDirectory($tgt);
    }
   
    for my $libfile ( qw( liblzma.a ) ) {
       
        my $tgt = qq($tgtlibfolder/$libfile);
        print qq(Removing  $libfile\n);
        unlink($tgt);
    }
}



1;
