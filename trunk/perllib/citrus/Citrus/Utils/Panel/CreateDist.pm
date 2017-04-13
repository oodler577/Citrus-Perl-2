#########################################################################################
# Package       Citrus::Utils::Panel::CreateDist
# Description:  Create Distribution Panel
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: CreateDist.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Panel::CreateDist;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :id :misc );
use Wx::Event qw( EVT_BUTTON EVT_TEXT );
use CP::Language;
use Citrus::Utils::Data::CreateCitrus;
use CP::Wx::ImagePath;

use CP::Wx::Controls;
use base qw( CP::Wx::Panel );

use CP::Wx::ValidatedCheckBox;
use CP::Wx::ValidatedSpinCtrl;

our $VERSION = '0.02';

__PACKAGE__->create_dual_accessors( qw( makenew makeold makenongui));

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    my $vdata = Citrus::Utils::Data::CreateCitrus->new;
    
    $self->SetValidationData( $vdata );
    
    #----------------------------------
    # Controls
    #----------------------------------
    
    my $dname_label = CP::Wx::StaticText->new($self, label => t('Distribution Name') );
    my $dname = Citrus::Utils::Panel::CreateDist::Name->new($self, vdata => $vdata, vdatafield => 'DistLongName' );
    
    my $release_label = CP::Wx::StaticText->new($self, label => t('Release Number') );
    my $release = CP::Wx::ValidatedSpinCtrl->new($self, vdata => $vdata, vdatafield => 'Release', min => 1, max => 999 );
    
    my $archive_label = CP::Wx::StaticText->new($self, label => t('Distribution Type') );
    
    my $archivelabel;
    if( CP::IsWindows() ) {
        $archivelabel = t('Create 7z Archive of Distribution');
    } elsif( CP::IsMac() ) {
        $archivelabel = t('Create dmg Archive of Distribution');
    } else {
        $archivelabel = t('Create tar.gz Archive of Distribution');
    }
    
    my $makenewtype = CP::Wx::ValidatedCheckBox->new($self, label => $archivelabel, vdata => $vdata, vdatafield => 'makenewstyle');
    
    #my $makeoldtype = CP::Wx::ValidatedCheckBox->new($self, label => t('Create Self Extracting Zip (large file)'), vdata => $vdata, vdatafield => 'makeoldstyle');
    
    my $makenongui_label = CP::Wx::StaticText->new($self, label => t('Non GUI Distrubtion') );
    my $makenongui = CP::Wx::ValidatedCheckBox->new($self, label => t('Create non replicating non GUI distribution (No Wx, wxWidgets or Citrus Utilities).'), vdata => $vdata, vdatafield => 'makenongui');
    
    my $splash_label = CP::Wx::StaticText->new($self, label => t('Utils Splash Logo') );
    
    my $splash = CP::Wx::ImagePath->new($self, vdata => $vdata,
                                               vdatafield => 'splashpath',
                                               readonly => 1,
                                               mustexist => 1,
                                               context => 'logosplashpath',
                                               imagetypes => [ 'png' ],
                                               displayimage => 1,
                                               displaymaxx   => 140,
                                               displaymaxy   => 80);
    
    my $customscript_label = CP::Wx::StaticText->new($self, label => t('Custom Install Script') );
   
    my $customscript = CP::Wx::Path->new($self,   vdata => $vdata,
                                            vdatafield => 'customscriptpath',
                                            readonly => 1,
                                            mustexist => 1,
                                            context => 'custominstallscriptpath',
                                            filemask => [ {text => 'Perl Scripts', mask => '*.pl' },
                                                          {text => 'All Files', mask => '*.*' } ],
                                            prompt => t('Select a Perl script to run as a custom installation script.'),
                                            );
    
    my $btnrestore = CP::Wx::Button->new($self, label => t('Restore Defaults'));
    my $btncreate = CP::Wx::Button->new($self, label => t('Create Distribution'));
    
    #----------------------------------
    # Events
    #----------------------------------
    
    EVT_TEXT($self, $dname, sub { shift->OnNameChanged( @_ ); } );
    EVT_BUTTON($self, $btnrestore, sub { shift->OnBtnRestoreDefaults( @_ ); } );
    EVT_BUTTON($self, $btncreate, sub { shift->OnBtnCreateDistribution( @_ ); } );
    
    #----------------------------------
    # Layout
    #----------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
    my $flexsizer = Wx::FlexGridSizer->new(1,2,10,20);
    $flexsizer->AddGrowableCol(1);
    $flexsizer->Add($dname_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($dname, 1, wxEXPAND|wxALL, 0);
    $flexsizer->Add($release_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($release, 0, wxALL, 0);
    $flexsizer->Add($archive_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($makenewtype, 0, wxEXPAND|wxALL, 0);
    #$flexsizer->AddSpacer(1);
    #$flexsizer->Add($makeoldtype, 0, wxEXPAND|wxALL, 0);
    $flexsizer->Add($makenongui_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($makenongui, 0, wxEXPAND|wxALL, 0);
    $flexsizer->Add($splash_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($splash, 1, wxEXPAND|wxALL, 0);
    $flexsizer->Add($customscript_label, 0, wxEXPAND|wxTOP, 3);
    $flexsizer->Add($customscript, 1, wxEXPAND|wxALL, 0);
    $mainsizer->Add($flexsizer, 0, wxEXPAND|wxALL, 10);
    my $buttonsizer = Wx::BoxSizer->new(wxHORIZONTAL);
    $buttonsizer->Add($btnrestore, 0, wxEXPAND|wxALL, 3);
    $buttonsizer->Add($btncreate, 0, wxEXPAND|wxALL, 3);
    $mainsizer->AddStretchSpacer(1);
    $mainsizer->Add($buttonsizer,0,wxALIGN_RIGHT, 10);
    $self->SetSizerAndFit($mainsizer);
    
    #----------------------------------
    # Setup & Return
    #----------------------------------
    
    return $self;
}

sub OnNameChanged {
    my ($self, $event) = @_;
    try {
        my $vdata = $self->GetValidationData;
        # use our validator to get the name so that
        # we get Perl appended by same logic
        my $namevalue = $event->GetEventObject
                              ->GetValidator
                              ->GetWindowValue;
        my $distname = $namevalue;
        $distname =~ s/ //g;
        $vdata->set_value('DistName', $distname);
    } catch {
        CP::LogFormatErrors($_, t('The application failed processing a name change')); 
    };
}

sub OnBtnCreateDistribution {
    my ($self, $event) = @_;
    try {
        my $vdata = $self->GetValidationData;
        $vdata->set_dirty(1);
        $self->WriteValidatedPanel;

        require Citrus::Dist::Create;
        
        my $newperl = Citrus::Dist::Create->new(
            distname      => $vdata->get_value('DistName'),
            longdistname  => $vdata->get_value('DistLongName'),
            release       => $vdata->get_value('Release'),
            signature     => $vdata->get_value('Signature'),
            custompath    => $vdata->get_value('customscriptpath'),
            makenewstyle  => $vdata->get_value('makenewstyle'),
            makeoldstyle  => $vdata->get_value('makeoldstyle'),
            makenongui    => $vdata->get_value('makenongui'),
        );
        
        if( $newperl->create_distribution ) {
            CP::LogMessage(t('The distribution was created successfully'));
        } else {
            croak(t('Failed to create distribution'));
        }
        
    } catch {
        CP::LogFormatErrors($_, t('The application failed attempting to create a distribution'));
    };
    $self->SetFocus;
}

sub OnBtnRestoreDefaults {
    my ($self, $event) = @_;
    try {
        $self->InitValidatedPanel;
    } catch {
        CP::LogFormatErrors($_, t('The application failed attempting to restore defaults')); 
    };
}

#######################################################

package Citrus::Utils::Panel::CreateDist::Name;

#######################################################
use CP::Perl;
use base qw( CP::Wx::TextCtrl );

__PACKAGE__->create_ro_accessors( qw( vdata vdatafield ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    $self->SetValidator( Citrus::Utils::Panel::CreateDist::NameValidator->new( $self->vdata, $self->vdatafield ));
    return $self;
}

#######################################################

package Citrus::Utils::Panel::CreateDist::NameValidator;

#######################################################
use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use CP::Language;

sub new {
    my($class, $vdata, $vdatafield) = @_;
    my $self = $class->SUPER::new( $vdata, $vdatafield );
    return $self;
}

sub Validate {
    my $self = shift;
    my $value = $self->GetWindow->GetValue;
    $value =~ s/^\s+//;
    $value =~ s/\s+$//;
    if($value !~ /^[A-Za-z]+[A-Za-z0-9_\- ]+$/) {
        $value =~ s/\&/\&\&/g;
        CP::LogError(t('"%s" is not a valid distribution name. Distribution names must begin with a letter and may contain letters, numbers, spaces, the underscore and dash.', $value));
        return 0;
    }
    
    if( $value =~ /citrus/i ) {
        my $makecitrus = $self->GetWindow->WaitForQuestion(t('Do you really want to include "Citrus" in the name of your distribution? It may confuse end users about the origin of your distribution.'));
        return 0 if !$makecitrus;
    }
    
    return 1;
}

sub GetWindowValue {
    my $self = shift;
    my $value = $self->SUPER::GetWindowValue;
    $value =~ s/^\s+//;
    $value =~ s/\s+$//;
    return $value;
}

1;
