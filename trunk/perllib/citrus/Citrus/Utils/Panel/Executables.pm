#########################################################################################
# Package       Citrus::Utils::Panel::Executables
# Description:  Create Distribution Panel
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: Executables.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Panel::Executables;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :id :misc :textctrl);
use Wx::Event qw( EVT_BUTTON );
use CP::Language;
use CP::Wx::ValidatedCheckBox;
use Citrus::Utils::Data::Executable;
use CP::Wx::Controls;
use base qw( CP::Wx::Panel );

__PACKAGE__->create_dual_accessors( qw( buttonstatus ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    my $vdata = Citrus::Utils::Data::Executable->new;
    $self->SetValidationData($vdata);

    #----------------------------------
    # Controls
    #----------------------------------
    
    my $appname_label = CP::Wx::StaticText->new($self, label => t('Application Name'));
    my $appname = CP::Wx::TextCtrl->new($self);
    $appname->SetValidator(Citrus::Utils::Panel::Executables::ValidateAppName->new( $vdata, 'appname'));
    
    my $execname_label = CP::Wx::StaticText->new($self, label => t('Executable Name'));
    my $execname = CP::Wx::TextCtrl->new($self);
    $execname->SetValidator(Citrus::Utils::Panel::Executables::ValidateExecName->new( $vdata, 'execname'));
    
    my $script_label = CP::Wx::StaticText->new($self, label => t('Source Script'));
    my $script = CP::Wx::Path->new($self,   readonly => 1,
                                            mustexist => 1,
                                            context => 'execscriptpath',
                                            filemask => [ {text => 'Perl Scripts', mask => '*.pl' },
                                                          {text => 'All Files', mask => '*.*' } ],
                                            prompt => t('Select a Perl script to wrap as executable.'),
                                            );
    
    my $iconfile;
    my $iconfile_label;
    if(!CP::IsLinux) {
        $iconfile_label = CP::Wx::StaticText->new($self, label => t('Icon File'));
        my $validtype  = (CP::IsWindows) ? 'ico' : 'icns';
        $iconfile = CP::Wx::ImagePath->new($self, vdata => $vdata,
                                               vdatafield => 'iconfile',
                                               readonly => 1,
                                               mustexist => 1,
                                               context => 'execiconfile',
                                               imagetypes => [ $validtype ],
                                               displayimage => 1,
                                               displaymaxx   => 40,
                                               displaymaxy   => 40,
                                               prompt => t('Select an Icon for your executable.'),
                                               );

    }
    
    $script->SetValidator(Citrus::Utils::Panel::Executables::ValidateScript->new( $vdata, 'scriptpath'));
    
    my $properties_label = CP::Wx::StaticText->new($self, label => t('Properties'));
    
    my $exectype = CP::Wx::ValidatedCheckBox->new($self,
            label => t('GUI Executable.'),
            vdata => $vdata, vdatafield => 'execgui');
    
    my $clearenv = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Clear Perl enviroment variables before run.'),
            vdata => $vdata, vdatafield => 'execclearenv');
    
    my $perlargs = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Allow Perl Interpreter arguments.'),
            vdata => $vdata, vdatafield => 'execallowperlargs');
    
    my $requireadmin;
    if( CP::IsWindows ) {
        $requireadmin = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Require Administrator.'),
            vdata => $vdata, vdatafield => 'requireadmin');
    }
    
    my $build_label = CP::Wx::StaticText->new($self, label => t('Build'));
    
    my $location = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Place executable in bin folder ( not apps folder ).'),
            vdata => $vdata, vdatafield => 'binexec');
    
    my $asany = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Enable execution before Perl has been relocated.'),
            vdata => $vdata, vdatafield => 'execasany');
    
    my $macosapp;
    if( CP::IsMac ) {
        $macosapp = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Bundle as MacOSX App'),
            vdata => $vdata, vdatafield => 'macosapp');
    }
    
    my $overwrite = CP::Wx::ValidatedCheckBox->new($self,
            label => t('Overwrite Existing Executable.'),
            vdata => $vdata, vdatafield => 'forceoverwrite');
    
    
    my $buttonreset = CP::Wx::Button->new($self, label => t('Reset Defaults'));
    my $buttoncreate = CP::Wx::Button->new($self, label => t('Create Executable'));
        
    #----------------------------------
    # EVENTS
    #----------------------------------
    EVT_BUTTON($self, $buttonreset, sub { shift->OnBtnReset( @_ ); } );
    EVT_BUTTON($self, $buttoncreate, sub { shift->OnBtnCreate( @_ ); } );
    
    #----------------------------------
    # Layout
    #----------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    
    my $flex2 = Wx::FlexGridSizer->new(2,2,5,5);
    $flex2->AddGrowableCol(1);
    $flex2->Add($appname_label, 0, wxTOP, 3);
    $flex2->Add($appname, 1, wxEXPAND|wxALL, 0);
    $flex2->Add($execname_label, 0, wxTOP, 3);
    $flex2->Add($execname, 1, wxEXPAND|wxALL, 0);
    $flex2->Add($script_label, 0, wxTOP, 3);
    $flex2->Add($script, 1, wxEXPAND|wxALL, 0);
    if(!CP::IsLinux) {
        $flex2->Add($iconfile_label, 0, wxTOP, 3);
        $flex2->Add($iconfile, 1, wxEXPAND|wxALL, 0);
    }
    $flex2->Add($properties_label, 0, wxALL, 0);
    $flex2->Add($exectype, 1, wxEXPAND|wxALL, 0);
    $flex2->AddSpacer(1);
    $flex2->Add($clearenv, 1, wxEXPAND|wxALL, 0);
    $flex2->AddSpacer(1);
    $flex2->Add($perlargs, 1, wxEXPAND|wxALL, 0);
    if(CP::IsWindows) {
        $flex2->AddSpacer(1);
        $flex2->Add($requireadmin, 1, wxEXPAND|wxALL, 0);
    }
    
    $flex2->Add($build_label, 0, wxALL, 0);
    $flex2->Add($location, 1, wxEXPAND|wxALL, 0);
    $flex2->AddSpacer(1);
    $flex2->Add($asany, 1, wxEXPAND|wxALL, 0);
    if(CP::IsMac) {
        $flex2->AddSpacer(1);
        $flex2->Add($macosapp, 1, wxEXPAND|wxALL, 0);
    }
    $flex2->AddSpacer(1);
    $flex2->Add($overwrite, 1, wxEXPAND|wxALL, 0);
    
    $mainsizer->Add($flex2, 0, wxEXPAND|wxALL, 10);
    
    my $buttonsizer = Wx::BoxSizer->new(wxHORIZONTAL);
    $buttonsizer->AddStretchSpacer(1);
    $buttonsizer->Add($buttonreset, 0, wxEXPAND|wxALL, 3);
    $buttonsizer->Add($buttoncreate, 0, wxEXPAND|wxALL, 3);
    
    $mainsizer->AddStretchSpacer(1);
    $mainsizer->Add($buttonsizer, 0, wxEXPAND|wxLEFT|wxRIGHT|wxBOTTOM, 10);
    $self->SetSizerAndFit($mainsizer);
    
    #----------------------------------
    # Cleanup and Return
    #----------------------------------
    
    return $self;
}

sub OnBtnReset {
    my( $self, $event) = @_;
    $self->InitValidatedPanel;
}

sub OnBtnCreate {
    my( $self, $event) = @_;
    my $busy = Wx::BusyInfo->new(t('Creating Executable'));
    CP::TheApp->Yield(1);
    return unless $self->Validate;
    my $error;
    try {
        $self->WriteValidatedPanel;
    } catch {
        $error = $_;
        $self->GetValidationData->set_dirty(1);
    };
    if(defined($error)) {
        CP::LogFormatErrors($error, t('Failed to create dependent executable'));
    } else {
        $self->InitValidatedPanel;
        CP::LogMessage(t('Dependent executable was created successfully.'));
    }
    
}


###################################################################

package Citrus::Utils::Panel::Executables::ValidateAppName;

###################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use CP::Language;

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    return $value;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->ChangeValue($newvalue);
}

sub Validate {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    
    # chars, numbers and spaces only.
    # minimum 1 char maximum 50 chars
    # must begin with a char
    
    $value =~ s/^\s+//;
    $value =~ s/\s+$//;
    
    my $invalidmsg = t('The application name "%s" is invalid. An application name may contain Characters, numbers and spaces. It must begin with a character. It must be between 1 and 50 characters in length.', $value);
    
    if(!$value || length($value) < 1 || length($value) > 50) {
        CP::LogError($invalidmsg);
        return 0;
    }
    
    if($value !~ /^[A-Za-z][A-Za-z0-9 ]*$/) {
        CP::LogError($invalidmsg);
        return 0;
    }
    
    return 1;  
}

###################################################################

package Citrus::Utils::Panel::Executables::ValidateExecName;

###################################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use CP::Language;

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    return $value;
}

sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->ChangeValue($newvalue);
}

sub Validate {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    
    # chars, numbers, dashes, period and underscore only
    # minimum 1 char maximum 50 chars
    # must begin with a char
    
    $value =~ s/^\s+//;
    $value =~ s/\s+$//;
    
    my $invalidmsg = t('The executable name "%s" is invalid. An executable name may contain characters, numbers, dashes, periods and the underscore. It must begin with a character. It must be between 1 and 50 characters in length.', $value);
    
    if(!$value || length($value) < 1 || length($value) > 50) {
        CP::LogError($invalidmsg);
        return 0;
    }
    
    if($value !~ /^[A-Za-z][A-Za-z0-9-_\.]*$/) {
        CP::LogError($invalidmsg);
        return 0;
    }
    
    return 1;  
}

###################################################################

package Citrus::Utils::Panel::Executables::ValidateScript;

###################################################################
use CP::Perl;
use CP::Wx::Path;
use base qw( CP::Wx::Path::Validator );
use CP::Language;

sub new {
    my($class, $vdata, $vdatafield ) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}


sub Validate {
    my $self = shift;
    my $value = $self->GetWindow->GetPath;
    if(!$value || !-f $value) {
        CP::LogError(t('You must provide a source script to wrap as an executable.'));
        return 0;
    }
    return 1;
}

1;
