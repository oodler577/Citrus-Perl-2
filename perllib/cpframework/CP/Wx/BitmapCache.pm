#########################################################################################
# Package       CP::Wx::BitmapCache
# Description:  BitmapCache
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: BitmapCache.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::BitmapCache;

#########################################################################################

use CP::Perl;
use Wx qw( :bitmap );
use CP::Language;

our $_cp_bitmapcache = {};

sub LoadBitmapLogLevel {
    my($self, $filename, $filetype) = @_;
    Wx::Log::EnableLogging(0);
    my $bmp;
    eval {
        $bmp = Wx::Bitmap->new($filename, $filetype);
    };
    my $errors = $@;
    Wx::Log::EnableLogging(1);
    die $@ if $@;
    return $bmp;
}

sub LoadBitmap {
    my( $filename, $filetype, $nocache ) = @_;
    $nocache ||= 0;
    return $_cp_bitmapcache->{$filename} if(exists($_cp_bitmapcache->{$filename}));
    my $bitmap = wxNullBitmap;
    CP::LogDebug(($nocache) ? 'Loading none cached Bitmap Resource from %s' : 'Caching Bitmap Resource from %s' , $filename);
    if( -e $filename ) {
        # we want to suppress warning level messages that wx throws
        # when bitmap files are perfectly loadable, but don't look
        # like the code thinks they should. (several png libaries
        # at least cause this problem).
        Wx::Log::EnableLogging(0);
        my $catcherrors;        
        try {
            $bitmap = Wx::Bitmap->new($filename, $filetype);
            $_cp_bitmapcache->{$filename} = $bitmap unless $nocache;
        } catch {
            # don't load this bitmap again
            $_cp_bitmapcache->{$filename} = wxNullBitmap;
            $catcherrors = $_;
        };
        Wx::Log::EnableLogging(1);
        CP::LogError(t('Could not load Bitmap resource  from %s : %s', $filename, $catcherrors)) if $catcherrors;
    } else {
        CP::LogError(t('Bitmap Resource  at %s not found', $filename));
    }
    return $bitmap;
}

sub ClearCache {
    $_cp_bitmapcache = {};
}

sub ReloadBitmap {
    my( $filename, $filetype, $nocache ) = @_;
    delete $_cp_bitmapcache->{$filename};
    LoadBitmap(  $filename, $filetype, $nocache  );
}

sub ClearBitmap {
    my( $filename ) = @_;
    delete $_cp_bitmapcache->{$filename};
}

1;
