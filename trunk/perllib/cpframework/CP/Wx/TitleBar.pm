#########################################################################################
# Package       CP::Wx::TitleBar
# Description:  TitleBar
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: TitleBar.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::TitleBar;

#########################################################################################

use CP::Perl;
use Wx qw( :id :window :misc :panel :sizer :systemsettings
           :font :bitmap :imagelist :colour :brush );
use Wx::Event qw( EVT_PAINT EVT_SIZE EVT_BUTTON );
use CP::Language;
use CP::Wx::Controls;

use base qw( CP::Wx::Panel );

our @properties = qw( ColourOneRGB ColourTwoRGB TextColourRGB Image);

__PACKAGE__->create_both_accessors( @properties );
__PACKAGE__->create_dual_accessors( qw( title ) );

our $systemhasgtx = ( defined(&Wx::GraphicsContext::Create) ) ? 1 : 0;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    if(CP::IsMac()) {
        $self->SetSize([-1, 25]);
    }
    
    my $userimage = $self->GetImage;
    $self->SetImage(CP::GetBitmapResource('image/default.png', wxBITMAP_TYPE_PNG)) if !$self->GetImage;
    $self->SetTitle( $self->title || '' );
    
    $self->SetBackgroundGrey;
    $self->SetTextColourRGB([255,255,255,210] );
    
    if( $systemhasgtx ) {
        EVT_PAINT($self, sub { $_[0]->OnEventPaintGraphicsContext( $_[1] ); });
    } else {
        EVT_PAINT($self, sub { $_[0]->OnEventPaintStandard( $_[1] ); });
    }
    EVT_SIZE($self, sub { $_[0]->OnEventSize( $_[1] ); });

    return $self;
}

sub SetBackgroundBlue {
    my $self = shift;
    $self->SetColourOneRGB([210,210,255]);
    $self->SetColourTwoRGB([115,115,130]);
}

sub SetBackgroundGrey {
    my $self = shift;
    $self->SetColourOneRGB([210,210,210]);
    $self->SetColourTwoRGB([130,130,130]);
}

sub SetBackgroundRed {
    my $self = shift;
    $self->SetColourOneRGB([255,210,210]);
    $self->SetColourTwoRGB([130,115,115]);
}

sub SetBackgroundGreen {
    my $self = shift;
    $self->SetColourOneRGB([210,255,210]);
    $self->SetColourTwoRGB([115,130,115]);
}

sub SetBackgroundAmber {
    my $self = shift;
    $self->SetColourOneRGB([255,240,180]);
    $self->SetColourTwoRGB([145,135,100]);
}

sub SetBackgroundYellow {
    my $self = shift;
    $self->SetColourOneRGB([255,255,210]);
    $self->SetColourTwoRGB([130,130,115]);
}

sub SetBackgroundMagenta {
    my $self = shift;
    $self->SetColourOneRGB([255,210,255]);
    $self->SetColourTwoRGB([130,115,130]);
    
}

sub SetBackgroundCyan {
    my $self = shift;
    $self->SetColourOneRGB([210,255,255]);
    $self->SetColourTwoRGB([115,130,130]);
}

sub GetTitle {
    my $self = shift;
    return $self->title;
}

sub SetTitle {
    my ($self, $title) = @_;
    $self->title($title);
    $self->SetToolTip($title);
    $self->Refresh;
}

sub OnEventPaintGraphicsContext {
    my ($self, $event) = @_;
    
    my $fontweight = ( CP::IsWindows() ) ? wxFONTWEIGHT_BOLD : wxFONTWEIGHT_BOLD;
    my $fontsize = ( CP::IsWindows() ) ? 9 : 13;
    my $fontname = ( CP::IsWindows() ) ? 'Arial' : 'Helvetica';
    
    my $dc = Wx::PaintDC->new($self);
    my $gcdc = Wx::GCDC->new($dc);   
    my $ctx = $gcdc->GetGraphicsContext;
    
    my $border  = 3;
    my $imgsize = 16;
    
    my ($width, $height) = $self->GetSizeWH();
    my $midx = int($width/2);
    my $midh = int($height/2);
    my $imgtop = $midh - int($imgsize/2);
    my $imgleft = $border;
        
    my $gbrush = $ctx->CreateLinearGradientBrush(
        $midx, 0, $midx, $height,
        Wx::Colour->new(@{ $self->GetColourOneRGB }),
        Wx::Colour->new(@{ $self->GetColourTwoRGB })
    );
    $ctx->SetBrush( $gbrush );
    $ctx->DrawRectangle(0,0,$width -1, $height -1);
    
    my $text = $self->GetTitle;
    my $font = Wx::Font->new($fontsize, wxFONTFAMILY_SWISS, wxFONTSTYLE_NORMAL, $fontweight, 0, $fontname, wxFONTENCODING_SYSTEM );
    $ctx->SetFont($font, Wx::Colour->new(@{ $self->GetTextColourRGB }));
    my ($tw, $th, $td, $te ) = $ctx->GetTextExtent( $text );
    my $posx = $midx - (int($tw/2));
    
    my $posy = int($height/2) - (int($th/2));
    $ctx->DrawText($text, $posx, $posy);
    $gcdc->DrawBitmap($self->GetImage, $imgleft, $imgtop, 1);
    $event->Skip(1);
}

sub OnEventPaintStandard {
    my ($self, $event) = @_;
    
    my $fontweight = ( CP::IsWindows() ) ? wxFONTWEIGHT_BOLD : wxFONTWEIGHT_BOLD;
    my $fontsize   = ( CP::IsWindows() ) ? 9 : 11;
    my $fontname   = ( CP::IsWindows() ) ? 'Arial' : 'Helvetica';
    
    my $dc = Wx::PaintDC->new($self);
    
    my $border  = 3;
    my $imgsize = 16;
    
    my ($width, $height) = $self->GetSizeWH();
    my $midx = int($width/2);
    my $midh = int($height/2);
    my $imgtop = $midh - int($imgsize/2);
    my $imgleft = $border;
    
    my @onecols = @{ $self->GetColourOneRGB };
    my @twocols = @{ $self->GetColourTwoRGB };
    $onecols[0] = int(($onecols[0] + $twocols[0])/ 2);
    $onecols[0] = 0 if $onecols[0] < 0;
    $onecols[1] = int(($onecols[1] + $twocols[1])/ 2);
    $onecols[1] = 0 if $onecols[1] < 0;
    $onecols[2] = int(($onecols[2] + $twocols[2])/ 2);
    $onecols[2] = 0 if $onecols[2] < 0;
    
    my $brush = Wx::Brush->new(Wx::Colour->new(@onecols), wxSOLID);
    
    $dc->SetBrush( $brush );
    $dc->DrawRectangle(0,0,$width -1, $height -1);
    
    my $text = $self->GetTitle;
    my $font = Wx::Font->new($fontsize, wxFONTFAMILY_SWISS, wxFONTSTYLE_NORMAL,
                             $fontweight, 0, $fontname, wxFONTENCODING_SYSTEM );
    $dc->SetFont($font);
    $dc->SetTextForeground(Wx::Colour->new(@{ $self->GetTextColourRGB }));
    my ($tw, $th, $td, $te ) = $dc->GetTextExtent( $text, $font );
    my $posx = $midx - (int($tw/2));
        
    my $posy = int($height/2) - (int($th/2));
    $dc->DrawText($text, $posx, $posy);
    $dc->DrawBitmap($self->GetImage, $imgleft, $imgtop, 1);
    $event->Skip(1);
}

sub OnEventSize {
    my ($self, $event) = @_;
    $event->Skip(1);
    $self->Refresh;
}

1;
