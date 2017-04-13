#########################################################################################
# Package       Citrus::Utils::Control::BitmapButtons
# Description:  Collection of Bitmap Buttons
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: BitmapButtons.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

#----------------------------------------------------------

package Citrus::Utils::Control::BitmapButtonBase;

#----------------------------------------------------------
use CP::Perl;
use Wx qw( :button );
use CP::Wx::Controls;
use base qw( CP::Wx::BitmapButton );
use Citrus::Utils::ArtProvider qw( :citrusart );
use CP;

__PACKAGE__->create_dual_accessors( qw( bitmapenabled bitmapdisabled ) );

sub new {
    my ($class, $parent, %args) = @_;    
    if(CP::IsWindows) {
        $args{style} = ( exists($args{style}) ) ? $args{style} | wxBU_AUTODRAW : wxBU_AUTODRAW;
    }
    my $self = $class->SUPER::new($parent, %args);
    $self->SetBitmapLabel(CitrusBitmap($self->bitmapenabled));
    $self->SetBitmapDisabled(CitrusBitmap($self->bitmapdisabled)) if $self->bitmapdisabled;
    $self->SetMinSize([25,25]) if CP::IsMac();
    return $self;
}

#----------------------------------------------------------

package Citrus::Utils::Control::ButtonRefresh;

#----------------------------------------------------------
use CP::Perl;
use base qw( Citrus::Utils::Control::BitmapButtonBase );

sub new {
    my ($class, $parent, %args) = @_;
    $args{bitmapenabled}  = 'refreshbutton';
    $args{bitmapdisabled} = 'refreshbuttondis';
    my $self = $class->SUPER::new($parent, %args);
    return $self;
}

#----------------------------------------------------------

package Citrus::Utils::Control::ButtonPlus;

#----------------------------------------------------------
use CP::Perl;
use base qw( Citrus::Utils::Control::BitmapButtonBase );

sub new {
    my ($class, $parent, %args) = @_;
    $args{bitmapenabled}  = 'plusbutton';
    $args{bitmapdisabled} = 'plusbuttondis';
    my $self = $class->SUPER::new($parent, %args);
    return $self;
}

#----------------------------------------------------------

package Citrus::Utils::Control::ButtonX;

#----------------------------------------------------------
use CP::Perl;
use base qw( Citrus::Utils::Control::BitmapButtonBase );

sub new {
    my ($class, $parent, %args) = @_;
    $args{bitmapenabled}  = 'xbutton';
    $args{bitmapdisabled} = 'xbuttondis';
    my $self = $class->SUPER::new($parent, %args);
    return $self;
}

#----------------------------------------------------------

package Citrus::Utils::Control::ButtonReinstall;

#----------------------------------------------------------
use CP::Perl;
use base qw( Citrus::Utils::Control::BitmapButtonBase );

sub new {
    my ($class, $parent, %args) = @_;
    $args{bitmapenabled}  = 'reinsbutton';
    $args{bitmapdisabled} = 'reinsbuttondis';
    my $self = $class->SUPER::new($parent, %args);
    return $self;
}

1;
