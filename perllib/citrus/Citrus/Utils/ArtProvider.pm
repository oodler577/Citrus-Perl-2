#########################################################################################
# Package       Citrus::Utils::ArtProvider
# Description:  Custom Art Provider
# Created       Sat Mar 31 20:19:38 2012
# SVN Id        $Id: ArtProvider.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::ArtProvider;

#########################################################################################

use CP::Perl;
use Wx qw( :bitmap wxTheApp :misc );
use Wx::ArtProvider qw( :artid :clientid );
use CP::Wx::BitmapCache;
use CP;
use base qw( Wx::PlArtProvider );

our %EXPORT_TAGS = (
  'citrusart'    => [ qw( CITRUS_ART_ID_FRAME_ICON CITRUS_ART_CLIENT_APP CitrusBitmap ) ],
);

#--------------------------------------------------------------------------------------------------
# Wx::ArtProvider Interface
#--------------------------------------------------------------------------------------------------

our @EXPORT_OK = ( @{$EXPORT_TAGS{citrusart}} );

sub CITRUS_ART_ID_FRAME_ICON () { 'CITRUS_ART_ID_FRAME_ICON' };
sub CITRUS_ART_CLIENT_APP    () { 'CITRUS_ART_CLIENT_APP' };

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub CreateBitmap {
    my( $self, $artid, $client, $size ) = @_;
    my $bitmap = wxNullBitmap;
    # on windows and wxWidgets 2.8.x the help controller buttons
    # have been hit with the ugly stick
    given ( $client ) {
        # Custom Icon For Help Frame
        when ( [ wxART_FRAME_ICON ] ) {
            my $usesize = ( $size->x == -1 ) ? Wx::Size->new(16,16) : $size;
            if( $artid eq wxART_HELP) {
                $bitmap = Wx::Bitmap->new( wxTheApp->GetIconBundle->GetIcon($usesize) );
            }
        }
        # Our application art
        when ( [ CITRUS_ART_CLIENT_APP ] ) {
            given( $artid ) {
                when( [ CITRUS_ART_ID_FRAME_ICON ] ) {
                    $bitmap = Wx::Bitmap->new( wxTheApp->GetIconBundle->GetIcon($size) );
                }
            }
        }
        when ( [ wxART_TOOLBAR ] ) {
            given( $artid ) {
                when( [ wxART_GO_DOWN ] ) {
                    $bitmap = ( CP::IsWindows() )
                        ? CitrusBitmap('helpgodown')
                        : wxNullBitmap; 
                }
                when( [ wxART_GO_UP ] ) {
                    $bitmap = ( CP::IsWindows() )
                        ? CitrusBitmap('helpgoup')
                        : wxNullBitmap; 
                }
                when( [ wxART_GO_BACK ] ) {
                    $bitmap = ( CP::IsWindows() )
                        ? CitrusBitmap('helpgoback')
                        : wxNullBitmap; 
                }
                when( [ wxART_GO_FORWARD ] ) {
                    $bitmap = ( CP::IsWindows()  )
                    ? CitrusBitmap('helpgoforward')
                    : wxNullBitmap; 
                }
                when( [ wxART_GO_TO_PARENT ] ) {
                    $bitmap = ( CP::IsWindows()  )
                    ? CitrusBitmap('helpgoparent')
                    : wxNullBitmap; 
                }
                when( [ wxART_HELP_SETTINGS ] ) {
                    $bitmap = ( CP::IsWindows()  )
                    ? CitrusBitmap('helpoption')
                    : wxNullBitmap; 
                }
                #when( [ wxART_HELP_SIDE_PANEL ] ) {
                #    $bitmap = CitrusBitmap('helpoption');
                #}
                #when( [ wxART_PRINT ] ) {
                #    $bitmap = CitrusBitmap('helpoption');
                #}
            }
        }
        when ( [ wxART_HELP_BROWSER ] ) {
            given( $artid ) {
                when( [ wxART_HELP_FOLDER ] ) {
                    $bitmap = CitrusBitmap('helpfolder');
                }
                when( [ wxART_HELP_BOOK ] ) {
                    $bitmap = CitrusBitmap('helpbook');
                }
            }
        }
        when ( [ wxART_BUTTON ] ) {
            given( $artid ) {
                when( [ wxART_ADD_BOOKMARK ] ) {
                    $bitmap = CitrusBitmap('helpadd');
                }
                when( [ wxART_DEL_BOOKMARK ] ) {
                    $bitmap = CitrusBitmap('helpdelete');
                }
            }
        }
        default {
            $bitmap = wxNullBitmap;
        }
    }
    
    return $bitmap;
}

#--------------------------------------------------------------------------------------------------
# CF::ArtProvider Interface
#--------------------------------------------------------------------------------------------------

our $citrus_bitmaps;

sub CitrusBitmap {
    my ($bitmapname, $nocache) = @_;
    $nocache ||= 0;
    croak(t('No bitmap named %s in application artprovider resources ', $bitmapname))
        if not exists $citrus_bitmaps->{$bitmapname};
    
    my $filepath = $citrus_bitmaps->{$bitmapname}->[0];
    my $filetype = $citrus_bitmaps->{$bitmapname}->[1];
    my $bitmap = CP::GetBitmapResource($filepath, $filetype, $nocache);
    return $bitmap;
}

$citrus_bitmaps = {
    
    splashlogo     => [ 'image/citrussplash.png',   wxBITMAP_TYPE_PNG ],
    
    helpgoup       => [ 'image/buttonup.png',       wxBITMAP_TYPE_PNG ],
    helpgodown     => [ 'image/buttondown.png',     wxBITMAP_TYPE_PNG ],
    helpgoback     => [ 'image/buttonleft.png',     wxBITMAP_TYPE_PNG ],
    helpgoforward  => [ 'image/buttonright.png',    wxBITMAP_TYPE_PNG ],
    helpgoparent   => [ 'image/buttonparent.png',   wxBITMAP_TYPE_PNG ],
    
    helpfolder       => [ 'image/folderblue.png',   wxBITMAP_TYPE_PNG ],
    helpbook         => [ 'image/citrus16.png',     wxBITMAP_TYPE_PNG ],
    
    helpadd          => [ 'image/buttonplus.png',   wxBITMAP_TYPE_PNG ],
    helpdelete       => [ 'image/buttonstop.png',   wxBITMAP_TYPE_PNG ],
    
    helpoption       => [ 'image/Aa.png',           wxBITMAP_TYPE_PNG ],
    
    refreshbutton    => [ 'image/buttonrefresh.png',   wxBITMAP_TYPE_PNG ],
    refreshbuttondis => [ 'image/buttonrefreshdis.png',wxBITMAP_TYPE_PNG ],
    plusbutton       => [ 'image/buttonplus.png',      wxBITMAP_TYPE_PNG ],
    plusbuttondis    => [ 'image/plusdisable.png',     wxBITMAP_TYPE_PNG ],
    xbutton          => [ 'image/buttonstop.png',      wxBITMAP_TYPE_PNG ],
    xbuttondis       => [ 'image/buttonstopdis.png',   wxBITMAP_TYPE_PNG ],
    reinsbutton      => [ 'image/override.png',      wxBITMAP_TYPE_PNG ],
    reinsbuttondis   => [ 'image/overridedis.png',   wxBITMAP_TYPE_PNG ],

};

1;
