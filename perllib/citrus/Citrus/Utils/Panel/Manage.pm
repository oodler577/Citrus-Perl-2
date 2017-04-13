#########################################################################################
# Package       Citrus::Utils::Panel::Manage
# Description:  Create Distribution Panel
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: Manage.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Panel::Manage;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :id :misc :textctrl);
use Wx::Event qw( EVT_BUTTON );
use CP::Language;
use CP::Wx::ValidatedText;
use Citrus::Utils::Data::Manage;
use CP::Wx::Controls;
use CP::Wx::Validator::BoolEnable;
use Citrus::Utils::Panel::Package;
use base qw( CP::Wx::Panel );
use Cwd;

use Citrus::Utils::Constant qw( :events );

__PACKAGE__->create_dual_accessors( qw( buttonstatus packagepanel mingwpath osxsdkctrl) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    my $vdata = Citrus::Utils::Data::Manage->new;
    $self->SetValidationData($vdata);

    #----------------------------------
    # Controls
    #----------------------------------
    
    my $dname_label = CP::Wx::StaticText->new($self, label => t('Distribution'));
    my $dname = CP::Wx::ValidatedText->new($self, vdata => $vdata, vdatafield => 'citrusname', style => wxTE_READONLY);
    my $version_label = CP::Wx::StaticText->new($self, label => t('Version'));
    my $version = CP::Wx::ValidatedText->new($self, vdata => $vdata, vdatafield => 'citrusversion', style => wxTE_READONLY);
    my $perl_label = CP::Wx::StaticText->new($self, label => t('Perl'));
    my $perl = CP::Wx::ValidatedText->new($self, vdata => $vdata, vdatafield => 'citrusperl', style => wxTE_READONLY);
    
    my $wincontrols = {};
    ### Mingw is static install now
    #if(CP::IsWindows) {
    #    $wincontrols->{mingw_label} = CP::Wx::StaticText->new($self, label => t('MinGW GCC'));
    #    $wincontrols->{mingw} = CP::Wx::TextCtrl->new($self, style => wxTE_READONLY);
    #    $wincontrols->{mingw}->SetValidator(Citrus::Utils::Panel::Manage::ValidateMinGW->new($vdata,'mingwgccpath'));
    #    $self->mingwpath($wincontrols->{mingw});
    #    $wincontrols->{btnmingw} =  CP::Wx::Button->new($self, label => t('Set GCC'));
    #    $wincontrols->{btnmingw}->SetValidator(CP::Wx::Validator::BoolEnable->new($vdata, 'citrusrelocated'));
    #}
    
    my $maccontrols = {};
    
    my $showdemoctrls = 0;
    
    if($showdemoctrls ) {
        $maccontrols->{sdk_label} = CP::Wx::StaticText->new($self, label => t('SDK'));
        $maccontrols->{sdk} = CP::Wx::TextCtrl->new($self, text => '/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX10.11.sdk', style => wxTE_READONLY);
        $self->osxsdkctrl($maccontrols->{sdk});
        $maccontrols->{btnsdk} =  CP::Wx::Button->new($self, label => t('Reset SDK'));
    }
    if(CP::IsMac()) {
        $maccontrols->{sdk_label} = CP::Wx::StaticText->new($self, label => t('SDK'));
        $maccontrols->{sdk} = CP::Wx::ValidatedText->new($self, style => wxTE_READONLY, vdata => $vdata, vdatafield => 'osxsdkpath');
        $self->osxsdkctrl($maccontrols->{sdk});
        $maccontrols->{btnsdk} =  CP::Wx::Button->new($self, label => t('Reset SDK'));
        $maccontrols->{btnsdk}->SetValidator(CP::Wx::Validator::BoolEnable->new($vdata, 'citrusrelocated'));
    }
    
    my $packagepanel = Citrus::Utils::Panel::Package->new($self, vdata => $vdata );
    $self->packagepanel($packagepanel);
    #----------------------------------
    # EVENTS
    #----------------------------------
    
    #if(CP::IsWindows) {
    #    EVT_BUTTON($self, $wincontrols->{btnmingw}, sub { shift->OnBtnGCC( @_ ) } );
    #}

    if(CP::IsMac () ) {
        EVT_BUTTON($self, $maccontrols->{btnsdk}, sub { shift->OnBtnOSXSDK( @_ ) } );
    }
    
    #----------------------------------
    # Layout
    #----------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    
    my $flex4 = Wx::FlexGridSizer->new(4,4,10,20);
    $flex4->AddGrowableCol(1);
    $flex4->AddGrowableCol(3);
    $flex4->Add($dname_label, 0, wxTOP, 3);
    $flex4->Add($dname, 1, wxEXPAND|wxALL, 0);
    $flex4->Add($version_label, 0, wxTOP, 3);
    $flex4->Add($version, 1, wxEXPAND|wxALL, 0);
    $flex4->Add($perl_label, 0, wxTOP, 3);
    $flex4->Add($perl, 1, wxEXPAND|wxALL, 0);
    
    my $flex3 = Wx::FlexGridSizer->new(2,3,10,20);
    $flex3->AddGrowableCol(1);
    
    if(CP::IsWindows) {
        $flex3->Add($wincontrols->{mingw_label}, 0, wxTOP, 3);
        $flex3->Add($wincontrols->{mingw}, 1, wxEXPAND|wxALL, 0);
        $flex3->Add($wincontrols->{btnmingw}, 1, wxALL|wxEXPAND, 0);
    }
    
    if(CP::IsMac () || $showdemoctrls ) {
        $flex3->Add($maccontrols->{sdk_label}, 0, wxTOP, 3);
        $flex3->Add($maccontrols->{sdk}, 1, wxEXPAND|wxALL, 0);
        $flex3->Add($maccontrols->{btnsdk}, 1, wxALL|wxEXPAND, 0);
    }
    
    $mainsizer->Add($flex4, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($flex3, 0, wxEXPAND|wxALL, 10);
    $mainsizer->Add($packagepanel, 1, wxEXPAND|wxLEFT|wxRIGHT|wxBOTTOM, 10);
    $self->SetSizerAndFit($mainsizer);
    
    #----------------------------------
    # Cleanup and Return
    #----------------------------------
    
    return $self;
}

sub OnBtnGCC {
    my( $self, $event ) = @_;
    try {
        my $index = Wx::GetSingleChoiceIndex(
            t('Select an option'),
            t('Setup GCC Compiler & Tools'),
            [ t('Download the binary MinGW distribution used to build this Perl.'),
              t('Select the path to an existing compatible MinGW distribution.'), ],
            $self
        );
        my $mingwpath;
        return if $index == -1; # user cancelled
        require Citrus::Utils::Handler::MinGW;
        my $handler = Citrus::Utils::Handler::MinGW->new($self);
        if($index == 0) {
            $mingwpath = $handler->download_gcc;
        } else {
            $mingwpath = $handler->get_gcc_path;
        }
        if( $mingwpath && -d $mingwpath) {
            $handler->set_gcc_path($mingwpath);
            # we want the transforms that the validator gives us
            $self->mingwpath->GetValidator->SetWindowValue($mingwpath);
            $self->RefreshValidatedPanel;
            CP::LogMessage(t('The MinGW GCC path was set to %s', CP::GetSystemPath($mingwpath)));
        }
    } catch {
        CP::LogFormatErrors($_, t('The application failed to process the Set GCC command.'));
    };
}

sub OnBtnOSXSDK {
    my( $self, $event ) = @_;
    
    try {
        require Citrus::Utils::Handler::OSX;
        my $handler = Citrus::Utils::Handler::OSX->new($self);
        my $sdkpath = $handler->reset_sdk;
        if($sdkpath && -d $sdkpath) {
            $self->osxsdkctrl->SetValue($sdkpath);
            $self->RefreshValidatedPanel;
            $self->TransferDataToWindow;
            CP::LogMessage(t('The OSX SDK path was reset to %s', $sdkpath));
        }
    } catch {
        CP::LogFormatErrors($_, t('The application failed to process the Reset SDK command.'));
    };
    
}

#########################################################################################

package Citrus::Utils::Panel::Manage::ValidateStatus;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use Wx qw( :colour );

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $text = $self->GetWindow->GetValue;
    my $value = ( $text eq 'PERL INSTALLATION OK') ? 1 : 0;
    return $value;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    my $text = ( $newvalue == 1 ) ? 'PERL INSTALLATION OK' : 'PERL NOT RELOCATED';
    my $col  = ( $newvalue == 1 ) ? Wx::Colour->new(0,127,0) : wxRED;
    $self->GetWindow->SetForegroundColour($col);
    $self->GetWindow->ChangeValue($text);
}

#########################################################################################

package Citrus::Utils::Panel::Manage::ValidateMinGW;

#########################################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use Wx qw( :colour );

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    $self->{truewindowvalue} = '';
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    return ( $self->{truevalue} ) ? CP::GetPerlPath($self->GetWindow->GetValue) : '';
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    my $text = 'NO GCC INSTALLED';
    my $col = wxRED;
    $self->{tootipvalue} = '';
    $self->{truevalue}   = 0;
    if( $newvalue && -d $newvalue ) {
        my $checkexec = qq($newvalue/bin/gcc.exe);
        my @output = qx($checkexec --version);
        if($output[0] =~ /perlmingw\.sf\.net/) {
            $text = CP::GetSystemPath($newvalue);
            $col = Wx::Colour->new(0,0,127);
            $self->{tootipvalue} = $output[0];
            $self->{truevalue} = 1;
        }
    }
    
    $self->GetWindow->SetToolTip($self->{tootipvalue});
    $self->GetWindow->SetForegroundColour($col);
    $self->GetWindow->ChangeValue($text);
}

sub Clone {
    my $self = shift;
    my $clone = $self->SUPER::Clone;
    $clone->{truewindowvalue} = $self->{truewindowvalue};
    return $clone;
}

1;

