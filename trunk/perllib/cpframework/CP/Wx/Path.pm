#########################################################################################
# Package       CP::Wx::Path
# Description:  Path Base
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Path.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Path;

#########################################################################################

use CP::Perl;
use Wx qw( :window :panel :textctrl :sizer);
use Wx::Event qw( EVT_BUTTON EVT_TEXT);
use CP::Language;
use CP::Wx::Event qw( :path );

use CP::Wx::Controls;
use base qw( CP::Wx::Panel );

our @properties = qw( TextBox Button MustExist PathType FileMask FileName Context Prompt);

__PACKAGE__->create_both_accessors( @properties );

__PACKAGE__->create_dual_accessors( qw( readonly vdata vdatafield ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    
    $self->SetMustExist(0)     if !defined($self->GetMustExist);
    $self->SetPathType('file') if !defined($self->GetPathType);
    
    #---------------------------------------------------------------------------------
    # controls
    #---------------------------------------------------------------------------------
    my $textbox = ( $self->readonly )
        ? CP::Wx::TextCtrl->new($self, style => wxTE_READONLY )
        : CP::Wx::TextCtrl->new($self);
    $self->SetTextBox($textbox);
    
    my $button = CP::Wx::Button->new($self, label => '...', size => [35, -1]);
    $self->SetButton($button);
    
    #---------------------------------------------------------------------------------
    # Layout
    #---------------------------------------------------------------------------------
    
    my $panelsizer = Wx::BoxSizer->new(wxVERTICAL);
    my $mainsizer  = Wx::BoxSizer->new(wxHORIZONTAL);
    $mainsizer->Add($textbox, 1, wxALL|wxEXPAND, 0);
    $mainsizer->Add($button, 0, wxLEFT|wxEXPAND, 3);
    $panelsizer->Add($mainsizer, 0, wxEXPAND|wxALL, 0);
    $self->SetSizer($panelsizer);
    
    #---------------------------------------------------------------------------------
    # Events
    #---------------------------------------------------------------------------------
    
    EVT_BUTTON($self, $button, sub { shift->OnEvtButton( @_); } );
    EVT_TEXT($self, $textbox, sub { shift->OnEvtTextChanged( @_); } );
    
    #---------------------------------------------------------------------------------
    # Validator
    #---------------------------------------------------------------------------------
    
    if( $self->vdata && $self->vdatafield ) {
        $self->SetValidator(CP::Wx::Path::Validator->new( $self->vdata, $self->vdatafield ));
    }
    return $self;
}

sub OnEvtTextChanged {
    my($self, $event) = @_;
    $event->Skip(1);
    my $newevent = Wx::CommandEvent->new(cpEVT_ID_PATH_CHANGED, $self->GetId);
    $newevent->SetString( $self->GetTextBox->GetValue );
    $self->AddPendingEvent($newevent);
}

sub OnEvtButton {
    my($self, $event) = @_;
    if($self->GetPathType eq 'file') {
        $self->_get_file;
    } else {
        $self->_get_directory;
    }
}

sub _get_file {
    my $self = shift;
   
    my %params;
    $params{filename}  = $self->GetFileName if $self->GetFileName;
    $params{filters}   = $self->GetFileMask if $self->GetFileMask;
    $params{context}   = $self->GetContext  if $self->GetContext;
    $params{prompt}    = $self->GetPrompt   if $self->GetPrompt;
    $params{mustexist} = $self->GetMustExist;
    
    my $filepath = $self->OpenFileDialog( %params );
    return if(!$filepath);
    $self->SetPath($filepath);
}

sub _get_directory {
    my $self = shift;
   
    my %params;
    $params{context}   = $self->GetContext if $self->GetContext;
    $params{prompt}    = $self->GetPrompt if $self->GetPrompt;
    $params{mustexist} = $self->GetMustExist;
    if($self->GetPath) {
        $params{defaultpath} = $self->GetPath;
    }
    my $dirpathpath = $self->DirectoryDialog(%params);
    return if(!$dirpathpath);
    $self->SetPath($dirpathpath);
}

sub SetPath {
    my($self, $value) = @_;
    my $newpath = ($value) ? CP::GetSystemPath($value) : $value;
    $self->GetTextBox->SetValue($newpath);
}

sub ChangePath {
    my($self, $value) = @_;
    my $newpath = ( $value ) ? CP::GetSystemPath($value) : $value;
    $self->GetTextBox->ChangeValue($newpath);
}

sub GetPath {
    my $self = shift;
    my $value = $self->GetTextBox->GetValue;
    my $newpath = ($value) ? CP::GetPerlPath($value) : $value;
    return $newpath;
}

#########################################################################################

package CP::Wx::Path::Validator;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    $self->GetWindow->GetPath;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->ChangePath($newvalue);
}



1;
