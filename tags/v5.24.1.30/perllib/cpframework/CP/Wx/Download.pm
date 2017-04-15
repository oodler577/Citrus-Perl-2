#########################################################################################
# Package       CP::Wx::Download
# Description:  Download with dialog
# Created       Fri May 06 11:06:18 2011
# SVN Id        $Id: Download.pm 2 2012-10-03 00:56:34Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
#               with thanks to http://wiki.wxperl.nl/w/index.php/Download_with_Progress_bar
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Download;

#########################################################################################

use strict;
use warnings;
use CP::Class;
use base qw( CP::Class );
use Wx qw( :progressdialog );
use LWP::UserAgent;
use CP;
use File::Temp;
use CP::Language;
use URI::Escape;

our @props = qw( _stored_url protocol timeout);

__PACKAGE__->create_dual_accessors( @props );

sub new {
    my ($class, %params) = @_;
    $params{protocol} ||= 'http';
    $params{timeout}  ||= '30';
    $params{_stored_url} = $params{url} || undef;
    my $self = $class->SUPER::new(\%params);
    return $self;
}

sub url {
    my ($self, $url) = @_;
    my $protocol;
    if( $url ) {
        if( $url =~ s/^(http|ftp|file):\/\/(.+)$/$2/ ) {
            $protocol = $1;
        }
        $self->_stored_url($url);
        $self->protocol($protocol) if $protocol;
    }
    $self->_stored_url;
}

sub download_with_dialog {
    my $self = shift;
    my $busy = Wx::BusyCursor->new();
    my $win = CP::TheApp->GetTopWindow;
    my $fh = File::Temp->new;
    binmode($fh);
    my $target = $self->protocol . '://' . $self->url;
    my $ua = LWP::UserAgent->new();
    $ua->env_proxy;
    $ua->timeout( $self->timeout );
    $ua->agent( CP::TheApp->GetAppName );
    
    my $datalength = 0;
    
    my $headeresponse = $ua->head( $target );
    
    if( !$headeresponse->is_success ) {
        CP::LogError(t('%s failed to retrieve the requested url : %s', CP::TheApp->GetAppName, $headeresponse->message ));
        return undef;
    }
    
    my $content_size = $headeresponse->headers()->header('content-length');
    
    my $progressflags = wxPD_AUTO_HIDE | wxPD_APP_MODAL | wxPD_REMAINING_TIME | wxPD_CAN_ABORT ;
    
    #                                wxPD_AUTO_HIDE | wxPD_APP_MODAL | wxPD_ELAPSED_TIME |
    #                                wxPD_ESTIMATED_TIME | wxPD_REMAINING_TIME | wxPD_CAN_ABORT  );
    
    CP::LogDebug('Download Content Size is %s', $content_size);
    
    # update code in Progress Dialog seems to overflow
    # with 32 bit ints.
    
    my $divfactor = 1;
    my $maxsize = $content_size;
    while ( $maxsize > 30000 ) {
        $maxsize /= 10;
        $divfactor *= 10;
    }
    $maxsize = int($maxsize);
    
    my $targetname = uri_unescape($self->url);
    my $maxdisplay = 80;
    if(length($targetname) > $maxdisplay)  {
        my @targetparts = split(/\//, $targetname);
        my $filename = pop(@targetparts);
        my $flen = length($filename);
        $targetname = $self->protocol . '://' . join('/', @targetparts);
        my $splitpoint = $maxdisplay - ( $flen + 4 );
        $targetname = substr($targetname, 0, $splitpoint) . '.../' . $filename;
    }
    
    $targetname .= '     '; # ugly code but it does look better in dialog
    
    # we need to limit the rate of dialog updates
    # as we will consume all CPU for our core if
    # we update on every chunk saved
    my $updatesize = $content_size / 100;
    my $currentsize = 0;
    my $pd = Wx::ProgressDialog->new( CP::TheApp->GetAppName . ' : Downloading File',
                                      $targetname,
                                      $maxsize,
                                      $win,
                                      $progressflags);
    
    my $contentresponse = $ua->get( $target, ':content_cb' =>
        sub {
            my($chunk, $robj, $pobj) = @_;
            $datalength += length( $chunk );
            print $fh $chunk;
            if(($datalength - $currentsize ) > $updatesize ) {
                # update the dialog every 1/100 of total $content_size
                $currentsize = $datalength;
                $busy = undef if $busy; # lose the busy cursor on first update
                my $continue = $pd->Update( int($datalength/$divfactor) );
                if( !$continue ) {
                    my $errmsg = t('User cancelled the file download.');
                    $robj->code(404);
                    $robj->message($errmsg);
                    die $errmsg;
                }
            }
        },
    );
    
    $pd->Destroy();
    
    if( !$contentresponse->is_success ) {
        CP::LogError(t('%s failed to download the requested file : %s', CP::TheApp->GetAppName, $contentresponse->message ));
        return undef;
    }

    $fh->unlink_on_destroy( 0 );
    
    return $fh->filename;
}

sub download {
    my $self = shift;
    my $fh = File::Temp->new;
    binmode($fh);
    my $target = $self->protocol . '://' . $self->url;
    my $ua = LWP::UserAgent->new();
    $ua->env_proxy;
    $ua->timeout( $self->timeout );
    $ua->agent( CP::TheApp->GetAppName );
    
    my $datalength = 0;
    
    my $headeresponse = $ua->head( $target );
    
    if( !$headeresponse->is_success ) {
        CP::LogError(t('%s failed to retrieve the requested url : %s', CP::TheApp->GetAppName, $headeresponse->message ));
        return undef;
    }
    
    my $content_size = $headeresponse->headers()->header('content-length');
    
    my $busy = Wx::BusyCursor->new();
    
    my $contentresponse = $ua->get( $target, ':content_cb' =>
        sub {
            my($chunk, $robj, $pobj) = @_;
            $datalength += length( $chunk );
            print $fh $chunk;
        },
    );
    
    if( !$contentresponse->is_success ) {
        CP::LogError(t('%s failed to download the requested file : %s', CP::TheApp->GetAppName, $contentresponse->message ));
        return undef;
    }

    $fh->unlink_on_destroy( 0 );
    
    return $fh->filename;
}

1;
