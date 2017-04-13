#########################################################################################
# Package       CP::Wx::ImagePath
# Description:  Image Selector
# Created       Mon Apr 02 15:46:17 2012
# SVN Id        $Id: ImagePath.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ImagePath;

#########################################################################################

use CP::Perl;
use CP::Wx::Path;
use CP::Wx::Controls;
use base qw( CP::Wx::Path );
use Wx qw( :bitmap :sizer :window :panel);
use CP::Language;
use CP::Wx::Event qw( EVT_CP_PATH_CHANGED );
use File::Temp;

use constant {
    CP_MACOS_ICNS => -100,
};

__PACKAGE__->create_dual_accessors( qw( imagetypes displayimage displaymaxx displaymaxy canvas) );

our %_supported = (
        bmp  => wxBITMAP_TYPE_BMP,
        png  => wxBITMAP_TYPE_PNG,
        jpg  => wxBITMAP_TYPE_JPEG,
        jpeg => wxBITMAP_TYPE_JPEG,
        xpm  => wxBITMAP_TYPE_XPM,
        ico  => wxBITMAP_TYPE_ICO,
        icns => CP_MACOS_ICNS,
    );

sub new {
    my ($class, $parent, %params) = @_;
    
    # overrides & defaults
    $params{context} ||= 'cpwximagepath';
    $params{prompt}  ||= t('Select an Image File');
    $params{pathtype} = 'file';
    $params{imagetypes} ||= [ (sort keys(%_supported) ) ];
    
    # create the filemask
    my $filter;
    for my $filetype ( @{ $params{imagetypes} } ) {
        croak(qq(File type $filetype is not supported by CP::Wx::ImagePath)) if not exists($_supported{$filetype});
        $filter .= ';' if $filter;
        $filter .= '*.' . $filetype;
    }
    croak(qq(You have not supplied any valid file types for the file dialog)) if !$filter;
    $params{filemask} = [ {text => 'Image Files', mask => $filter } ];
    
    
    my $self = $class->SUPER::new($parent, %params);
    
    unless( defined($self->displaymaxx) ) {
        $self->displaymaxx( 75 );
    }
    
    unless( defined($self->displaymaxy) ) {
        $self->displaymaxy( $self->displaymaxx );
    }
    
    if( $self->displayimage ) {
        my $canvas = CP::Wx::ImagePath::Canvas->new($self, size => [$self->displaymaxx + 4, $self->displaymaxy + 4], style => wxTAB_TRAVERSAL|wxBORDER_THEME );
        $self->GetSizer->Add($canvas,0,wxTOP|wxALIGN_LEFT,10);
        $self->canvas( $canvas );
        EVT_CP_PATH_CHANGED($self, $self, sub { shift->OnPathChanged( @_ ) } );
    }
    
    return $self;
}

sub TransferDataToWindow {
    my $self = shift;
    $self->SUPER::TransferDataToWindow;
    if($self->vdata && $self->vdatafield) {
        my $validator = $self->GetValidator;
        $self->reset_canvas( $validator->GetDataValue );
    }
    1;
}

sub reset_canvas {
    my($self, $filepath) = @_;
    if( $filepath ) {
        if( $filepath && $filepath =~ /\.([a-z]+)$/i ) {
            my $filesuffix = lc($1);
            my $filetype = (exists($_supported{$filesuffix})) ? $_supported{$filesuffix} : undef;
            if( $filetype ) {
                $self->canvas->set_image($filepath, $filetype, $self->displaymaxx, , $self->displaymaxy);
            }
        }
    } else {
        $self->canvas->set_image($filepath, 0, 0);
    }
    $self->canvas->Refresh;
}

sub OnPathChanged {
    my ($self, $event) = @_;
    $self->reset_canvas($event->GetString);
}


#########################################################################################

package CP::Wx::ImagePath::Canvas;

#########################################################################################
use CP::Perl;
use base qw( CP::Wx::Panel);
use Wx qw( :colour :image :brush :bitmap );
use Wx::Event qw( EVT_PAINT );

use constant {
    CP_MACOS_ICNS => -100,
};

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    #$self->SetBackgroundColour(wxWHITE);
    EVT_PAINT($self, sub { shift->OnEvtPaint( @_ ) } );
    return $self;
}

sub OnEvtPaint {
    my ($self, $event) = @_;
    my $dc = Wx::PaintDC->new($self);
    $dc->Clear;
    return if !$self->{bitmap};
    
    my $cs = $self->GetClientSize;
    my $left = ( $cs->x > $self->{bitmap}->GetWidth )
        ? int( ( $cs->x - $self->{bitmap}->GetWidth) / 2)
        : 0;
    
    my $top = ( $cs->y > $self->{bitmap}->GetHeight )
        ? int( ( $cs->y - $self->{bitmap}->GetHeight) / 2)
        : 0;
        
    
    $dc->DrawBitmap($self->{bitmap}, $left, $top, 0);
}

sub set_image {
    my( $self, $filepath, $filetype, $maxx, $maxy ) = @_;
    $self->{bitmap} = undef;
    if( $filepath ) {
        my $usefilepath = $filepath;
        my $usefiletype = $filetype;
        my $tempfh;
        if( $filetype == CP_MACOS_ICNS ) {
            $usefiletype = wxBITMAP_TYPE_PNG;
            $tempfh = File::Temp->new( SUFFIX => '.png' );
            $usefilepath = $tempfh->filename;
            my $command =  qq(sips -s format png -z $maxx $maxy \"$filepath\" --out \"$usefilepath\");
            CP::LogDebug('Calling %s', $command);
            system($command);
        }
        
        my $bitmap = CP::LoadBitmap( $usefilepath, $usefiletype );
        return unless( $bitmap && $bitmap->IsOk );
        
        my $bh = $bitmap->GetHeight;
        my $bw = $bitmap->GetWidth;
        
        my $canvasproportion = ( $maxx / $maxy );
        my $bitmapproportion = ( $bw / $bh );
        
        my $scalefactor;
        
        if( $bw > $bh ) {
            if($canvasproportion < $bitmapproportion) {
                $scalefactor = ($bw > $maxx) ? ($maxx / $bw) : 0;
            } else {
                $scalefactor = ($bh > $maxy) ? ($maxy / $bh) : 0;
            }
        } else {
            if($canvasproportion > $bitmapproportion) {
                $scalefactor = ($bh > $maxy) ? ($maxy / $bh) : 0;
            } else {
                $scalefactor = ($bw > $maxx) ? ($maxx / $bw) : 0;
            }
        }
        
        if( $scalefactor  ) {
            $bh = int( $bh * $scalefactor );
            $bw = int( $bw * $scalefactor );
            my $image = $bitmap->ConvertToImage;
            $image->Rescale($bw,$bh, wxIMAGE_QUALITY_HIGH );
            $bitmap = Wx::Bitmap->new($image);
        }
        $self->{bitmap} = $bitmap;
    }
}



1;
