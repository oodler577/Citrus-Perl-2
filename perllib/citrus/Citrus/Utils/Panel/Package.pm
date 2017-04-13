#########################################################################################
# Package       Citrus::Utils::Panel::Package
# Description:  Create Distribution Panel
# Created       Sat Mar 31 21:25:00 2012
# SVN Id        $Id: Package.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Panel::Package;

#########################################################################################

use CP::Perl;
use Wx qw( :sizer :id :misc :textctrl :listctrl :window :staticline :colour );
use Wx::Event qw( EVT_BUTTON );
use CP::Language;
use CP::Wx::ValidatedText;
use CP::Wx::Controls;
use base qw( CP::Wx::Panel );
use CP::Wx::Validator::Epoch;
use CP::Wx::Validator::BoolEnable;
use Citrus::Utils::Control::BitmapButtons;
use CP::Wx::Event qw( :all );
use Citrus::VendorPack;

__PACKAGE__->create_dual_accessors( qw(
    buttonrefresh buttoninstall lastrefresh listview
    itemdetail itemdetaillabel buttonremove
    buttonreinstall vdata ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    
    #----------------------------------
    # Controls
    #----------------------------------
    #my $top_label = CP::Wx::StaticText->new($self, label => t('Updates'));
    my $currcat_label = CP::Wx::StaticText->new($self, label => t('Catalog Timestamp'));
    my $currcat = CP::Wx::ValidatedText->new($self, vdata => $self->vdata, vdatafield => 'catalogversion', style => wxTE_READONLY);
    my $lupdate_label = CP::Wx::StaticText->new($self, label => t('Last Catalog Refresh'));
    my $lupdate = CP::Wx::TextCtrl->new($self, style => wxTE_READONLY);
    $lupdate->SetValidator(CP::Wx::Validator::Epoch->new($self->vdata, 'catalogdate', 'localtime'));
    
    $self->lastrefresh( $lupdate );
    
    my $list = Citrus::Utils::Panel::Package::List->new($self, style => wxLC_VIRTUAL|wxLC_REPORT|wxLC_SINGLE_SEL|wxBORDER_NONE);
    $list->SetValidator(Citrus::Utils::Panel::Package::ListValidator->new($self->vdata, 'packages'));
    $self->listview($list);
    
    my $itemdetail_label = CP::Wx::StaticText->new($self, label => '');
    $self->itemdetaillabel($itemdetail_label);
    my $itemdetail = CP::Wx::TextCtrl->new($self, style => wxTE_READONLY|wxTE_MULTILINE);
    $self->itemdetail($itemdetail);
    $itemdetail->SetBackgroundColour(Wx::Colour->new(230,230,230));
    $itemdetail->SetForegroundColour(Wx::Colour->new(40,40,40));
    
    my $buttonrefresh = Citrus::Utils::Control::ButtonRefresh->new($self);
    $buttonrefresh->SetToolTip(t('Refresh Package Catalog'));
    $self->buttonrefresh($buttonrefresh);
    $buttonrefresh->SetValidator(CP::Wx::Validator::BoolEnable->new($self->vdata, 'citrusrelocated'));
    
    my $buttoninstall = Citrus::Utils::Control::ButtonPlus->new($self);
    $buttoninstall->SetToolTip(t('Install Selected Package'));
    $self->buttoninstall($buttoninstall);
    $buttoninstall->Enable(0);
    
    my $buttonreinstall = Citrus::Utils::Control::ButtonReinstall->new($self);
    $buttonreinstall->SetToolTip(t('Reinstall the Selected Package'));
    $self->buttonreinstall($buttonreinstall);
    $buttonreinstall->Enable(0);
    
    #my $buttonremove = Citrus::Utils::Control::ButtonX->new($self);
    #$buttonremove->SetToolTip(t('Remove Selected Package'));
    #$self->buttonremove($buttonremove);
    #$buttonremove->Enable(0);
    
    #----------------------------------
    # EVENTS
    #----------------------------------
    
    EVT_BUTTON($self, $buttonrefresh, sub { shift->OnBtnRefresh( @_ ) } );
    EVT_BUTTON($self, $buttoninstall, sub { shift->OnBtnInstall( @_ ) } );
    EVT_BUTTON($self, $buttonreinstall, sub { shift->OnBtnReinstall( @_ ) } );
    #EVT_BUTTON($self, $buttonremove, sub { shift->OnBtnRemove( @_ ) } );
    EVT_CP_VIRTUAL_SELECTION_CHANGED($self, $list, sub { shift->OnEvtSelectionChanged( @_ ); });
    
    #----------------------------------
    # Layout
    #----------------------------------
    
    my $mainsizer = Wx::BoxSizer->new(wxVERTICAL);
     
    my $topsizer = Wx::BoxSizer->new(wxHORIZONTAL);
    $topsizer->Add($currcat_label, 0, wxTOP, 3);
    $topsizer->Add($currcat, 1, wxLEFT|wxRIGHT|wxEXPAND, 10);
    $topsizer->Add($lupdate_label, 0, wxTOP, 3);
    $topsizer->Add($lupdate, 1, wxLEFT|wxEXPAND, 10);
    $mainsizer->Add($topsizer, 0, wxEXPAND|wxBOTTOM, 10);
    $mainsizer->Add(Wx::StaticLine->new($self),0, wxALL|wxEXPAND, 0);
    
    my $listsizer = Wx::BoxSizer->new(wxHORIZONTAL);
    $listsizer->Add($list,1,wxALL|wxEXPAND, 0);
    my $line = Wx::StaticLine->new($self,-1, wxDefaultPosition, [1,1], wxLI_VERTICAL);
    $listsizer->Add($line, 0, wxEXPAND|wxALL, 0);
    my $lbuttonsizer = Wx::BoxSizer->new(wxVERTICAL);
    $lbuttonsizer->Add($buttonrefresh, 0, wxALL|wxEXPAND, 0);
    $lbuttonsizer->Add($buttoninstall, 0, wxALL|wxEXPAND, 0);
    $lbuttonsizer->Add($buttonreinstall, 0, wxALL|wxEXPAND, 0);
    #$lbuttonsizer->Add($buttonremove, 0, wxALL|wxEXPAND, 0);
    $listsizer->Add($lbuttonsizer, 0, wxALL|wxEXPAND, 0);
    
    $mainsizer->Add($listsizer, 2, wxEXPAND|wxTOP, 5);
    $mainsizer->Add(Wx::StaticLine->new($self),0, wxTOP|wxBOTTOM|wxEXPAND, 5);
    $mainsizer->Add($itemdetail_label, 0, wxEXPAND|wxLEFT|wxBOTTOM, 5 );
    #$mainsizer->Add(Wx::StaticLine->new($self),0, wxTOP|wxBOTTOM|wxEXPAND, 5);
    $mainsizer->Add($itemdetail, 1, wxEXPAND|wxTOP|wxLEFT|wxRIGHT, 0);
    
    $self->SetSizerAndFit($mainsizer);
    
    #----------------------------------
    # Cleanup and Return
    #----------------------------------
    
    return $self;
}

sub OnBtnRefresh {
    my($self, $event) = @_;
    my $error;
    try {
        my $busy = Wx::BusyInfo->new(t('Refreshing Package Catalog'));
        CP::TheApp->Yield(1); # Necessary on some platforms for Wx::BusyInfo refresh
        my $vpack = Citrus::VendorPack->new;
        $vpack->read_repository;
    } catch {
        $error = $_;  
    };
    if($error) {
        CP::LogFormatErrors($error, t('Failed to refresh package catalog.'));
    } else {
        $self->GetParent->InitValidatedPanel;
        CP::LogMessage(t('The package catalog has been refreshed.'));
    }
    $self->listview->Refresh;
}

sub OnBtnInstall {
    my($self, $event) = @_;
    my @items = $self->listview->GetSelectedItems;
    unless ( @items ) {
        return;
    }
    my $error;
    my $description;
    my $result = try {
        
        my $item = $items[0];
        
        my $packagebase = $self->listview->GetItemTextForItem($item, 3);
        $description = $self->listview->GetItemTextForItem($item, 0);
        
        my $vmaster = Citrus::VendorPack->new;
        my $package = $vmaster->get_object_for_packagebase( $packagebase );
        
        my $conflicts = $package->get_installed_conflicts;
        my $requires  = $package->get_required_modules;
        
        my $msg = t('Do you want to install the package "%s" ?', $description);
        
        if( @$conflicts) {
            $msg .= qq(\n\n) . t('The following conflicting packages will removed:') . qq(\n\n);
            for ( @$conflicts ) {
                $msg .= $_->{packname} . qq(\n);
            }
            $msg .= qq(\n);
        }
        
        if( @$requires) {
            $msg .= t('The following required packages will also be installed:') . qq(\n\n);
            for ( @$requires ) {
                $msg .= $_->{packname} . qq(\n);
            }
        }
        
        return 0 unless $self->WaitForQuestion($msg);
        
        require Citrus::Utils::Handler::Package;
        my $handler = Citrus::Utils::Handler::Package->new();
        return $handler->install_package( $packagebase );
        
    } catch {
        $error = $_;  
    };
    if($error) {
        CP::LogFormatErrors($error, t('Failed to install package "%s".', $description));
    } elsif( $result ) {
        $self->GetParent->InitValidatedPanel;
        $self->ResetListButtons;
        CP::LogMessage(t('Package "%s" was installed successfully.', $description));
    }
    $self->listview->Refresh;
}

sub OnBtnReinstall {
    my($self, $event) = @_;
    my @items = $self->listview->GetSelectedItems;
    unless ( @items ) {
        return;
    }
    my $error;
    my $description;
    my $result = try {
        
        my $item = $items[0];
        
        my $packagebase = $self->listview->GetItemTextForItem($item, 3);
        $description = $self->listview->GetItemTextForItem($item, 0);
        
        my $vmaster = Citrus::VendorPack->new;
        my $package = $vmaster->get_object_for_packagebase( $packagebase );
        
        my $conflicts = $package->get_installed_conflicts;
        my $requires  = $package->get_required_modules;
        
        my $msg = t('Do you want to Reinstall the package "%s" ?', $description);
        
        if( @$conflicts) {
            $msg .= qq(\n\n) . t('The following conflicting packages will removed:') . qq(\n\n);
            for ( @$conflicts ) {
                $msg .= $_->{packname} . qq(\n);
            }
            $msg .= qq(\n);
        }
        
        if( @$requires) {
            $msg .= t('The following required packages will also be installed:') . qq(\n\n);
            for ( @$requires ) {
                $msg .= $_->{packname} . qq(\n);
            }
        }
        
        return 0 unless $self->WaitForQuestion($msg);
        
        require Citrus::Utils::Handler::Package;
        my $handler = Citrus::Utils::Handler::Package->new();
        return $handler->install_package( $packagebase );
        
    } catch {
        $error = $_;  
    };
    if($error) {
        CP::LogFormatErrors($error, t('Failed to install package "%s".', $description));
    } elsif( $result ) {
        $self->GetParent->InitValidatedPanel;
        $self->ResetListButtons;
        CP::LogMessage(t('Package "%s" was installed successfully.', $description));
    }
    $self->listview->Refresh;
}

sub OnBtnRemove {
    my($self, $event) = @_;
        my @items = $self->listview->GetSelectedItems;
    unless ( @items ) {
        return;
    }
    my $error;
    my $description;
    my $result = try {
        
        my $item = $items[0];
        
        my $packagebase = $self->listview->GetItemTextForItem($item, 3);
        $description = $self->listview->GetItemTextForItem($item, 0);
        
        
        my $msg = t('Are you sure you want to remove the package "%s" ?', $description);
        
        return 0 unless $self->WaitForQuestion($msg);
        
        require Citrus::Utils::Handler::Package;
        my $handler = Citrus::Utils::Handler::Package->new();
        return $handler->remove_package( $packagebase );
        
    } catch {
        $error = $_;  
    };
    if($error) {
        CP::LogFormatErrors($error, t('Failed to remove package "%s".', $description));
    } elsif( $result ) {
        $self->GetParent->InitValidatedPanel;
        $self->ResetListButtons;
        CP::LogMessage(t('Package "%s" was removed successfully.', $description));
    }
    $self->listview->Refresh;
    
}

sub OnEvtSelectionChanged {
    my($self, $event) = @_;
    $self->ResetListButtons;
    my $newlabel = '';
    my $newdetail = '';
    my @items = $self->listview->GetSelectedItems;
    if( @items ) {
        my $item = $items[0];
        my $description = $self->listview->GetItemTextForItem($item, 9);
        $description .= '.' if $description !~ /\.$/;
        my @modules     = sort @{ $self->listview->GetItemTextForItem($item, 10) };
        my $shortname   = $self->listview->GetItemTextForItem($item, 0);
        $newdetail .= $description . ' Major modules included :-' . qq(\n);
        $newdetail .= join(qq(\n), @modules);
        $newdetail .= qq(\n\nPackage File Name : ) . $self->listview->GetItemTextForItem($item, 11);
        $newlabel = $shortname . ' ' . t('Detail');
    }
    $self->itemdetail()->ChangeValue($newdetail);
    $self->itemdetaillabel->SetLabel($newlabel);
}

sub ResetListButtons {
    my $self = shift;
    my @items = $self->listview->GetSelectedItems;
    unless ( @items ) {
        $self->buttoninstall->Enable(0);
        #$self->buttonremove->Enable(0);
        return;
    }
    my $item = $items[0];
    my $iteminstalled = $self->listview->GetDataTable->get_data()->[$item]->[1];
    my $itemavailable = $self->listview->GetDataTable->get_data()->[$item]->[2];
    my $canremove     = $self->listview->GetDataTable->get_data()->[$item]->[8];
    
    my $reinstallavailableflag = ( $canremove ) ? 0 : 1;
    
    if($iteminstalled) {
        #$self->buttonremove->Enable($canremove);
        if($itemavailable > $iteminstalled) {
            $self->buttoninstall->Enable(1);
            $self->buttonreinstall->Enable(0);
        } else {
            $self->buttoninstall->Enable(0);
            $self->buttonreinstall->Enable($reinstallavailableflag);
        }
    } elsif($itemavailable){
        $self->buttoninstall->Enable(1);
        #$self->buttonremove->Enable(0);
        $self->buttonreinstall->Enable(0);
    } else {
        $self->buttoninstall->Enable(0);
        #$self->buttonremove->Enable(0);
        $self->buttonreinstall->Enable(0);
    }
}

#########################################################################################

package Citrus::Utils::Panel::Package::List;

#########################################################################################
use CP::Perl;
use Wx;
use CP::Wx::ListVirtual;
use base qw( CP::Wx::ListVirtual );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    $self->SetSortable(1);
    $self->SetDataTable( Citrus::Utils::Panel::Package::ListData->new() );
    return $self;
}

sub GetControlData { $_[0]->GetDataTable->get_control_data; }

sub SetControlData {
    my($self, $data) = @_;
    $self->GetDataTable->set_control_data($data);
    my $rowcount = $self->GetDataTable->get_rowcount;
    $self->SetItemCount( $rowcount );
}

#########################################################################################

package Citrus::Utils::Panel::Package::ListData;

#########################################################################################

use CP::Perl;
use base qw( CP::Wx::ListVirtual::DataTable );
use CP;
use CP::Language;
use CP::Constant qw( :controls :wxversion );
use feature qw( switch );
use Wx qw( :font :colour :systemsettings );

sub new {
    my ($class, %parms) = @_;
    
    $parms{data} = [] if !defined($parms{data});
    $parms{columncount} = 3;
    $parms{headertext} = [ t('Package Description'), t('Installed'), t('Update Available') ];
    $parms{headerwidth} = [ 350, 70, 100 ];
    $parms{imagepaths} = [ 'image/yes.png',
                           'image/avail.png',
                           'image/update.png',
                           'image/no.png',
                           'image/default.png' ];
    
    my $normalfont = Wx::SystemSettings::GetFont(wxSYS_DEFAULT_GUI_FONT);
    my $boldfont = Wx::SystemSettings::GetFont(wxSYS_DEFAULT_GUI_FONT);
    $boldfont->SetWeight(wxFONTWEIGHT_BOLD);
    
    my $missingattribute = Wx::ListItemAttr->new(
        Wx::Colour->new(0,0,0), wxWHITE, $normalfont
    );
    my $instattribute = Wx::ListItemAttr->new(
        Wx::Colour->new(0,127,0), wxWHITE, $boldfont
    );
    my $noinstattribute = Wx::ListItemAttr->new(
        Wx::Colour->new(127,0,0), wxWHITE, $normalfont
    );
    my $updateattribute = Wx::ListItemAttr->new(
        Wx::Colour->new(227,127,10), wxWHITE, $boldfont
    );
    
    $parms{attributes} = [
                          $instattribute,
                          $noinstattribute,
                          $updateattribute,
                          $missingattribute
                          ];
   
    $parms{sortmethod} = [ CP_COLSORT_SENSITIVE, CP_COLSORT_SENSITIVE, CP_COLSORT_SENSITIVE ];
    
    my $self = $class->SUPER::new( %parms );
    return $self;
}

sub get_control_data {
    my $self = shift;
    my @rawdata = ();
    for my $datarow ( $self->enum_data ) {
        push(@rawdata, { package_name      => $datarow->[3],
                         installed_version => $datarow->[1],
                         available_version => $datarow->[2],
                         package_file      => $datarow->[11],
                       }
            );
    }
    my @data = sort { $a->{package_name} cmp $b->{package_name} } @rawdata;
    return \@data;
}

sub set_control_data {
    my($self, $items) = @_;
    
    my @rawdata = ();
    for my $item( @$items ) {
        # rawdata contains
        # 1 the display columns
        # 2 the primary key
        # 3 a reference to an attribute array
        # 4 an image index for each display col
        # 5 any extra none display data items
        
        my $packageclass = 'Citrus::VendorPack::' . $item->{package_name};
        my($info, @modules, $canremove, $description, $idx1, $idx2, $idx3, $attr);
        if(  $packageclass->require ) {
            my $package = $packageclass->new;
            @modules = $package->get_modulelist;
            $info = $package->packname,
            $canremove = $package->can_remove;
            $description = $package->description;
            if( $item->{installed_version} == 0) {
                if( $item->{available_version} ) {
                    # not installed but package is available
                    $idx1 = 1;
                    $idx2 = 4;
                    $idx3 = 0;
                    $attr = 1;
                } else {
                    # not installed and nothing available
                    $idx1 = $idx2 = $idx3 = 4;
                    $attr = 3;
                }
            } elsif( $item->{available_version} > $item->{installed_version} ) {
                # installed but update is available
                $idx1 = 2;
                $idx2 = 0;
                $idx3 = 1;
                $attr = 2;
            } else {
                # current version installed
                $idx1 = 0;
                $idx2 = 0;
                $idx3 = 4;
                $attr = 0;
            }
        } else {
            $attr = 3;
            @modules = ();
            $info = $item->{package_name},
            $canremove = 0;
            $description = qq($item->{package_name} : package no longer available);
            $idx1 = $idx2 = $idx3 = 4;
        }
        
        push(@rawdata, [ $info,
                         $item->{installed_version},
                         $item->{available_version},
                         $item->{package_name},
                         $attr,
                         $idx1,
                         $idx2,
                         $idx3,
                         $canremove,  # index 8
                         $description, # index 9
                         \@modules, # index 10
                         $item->{package_file}, # 11
                         ]); # col_1, pkey, attridx, imgidx_1
    }
    
    # sort on package name
    my @data = sort { $a->[3] cmp $b->[3] } @rawdata;
    
    $self->set_data(\@data);
}

#sub get_item_column_image {
#    my($self, $item, $colindex) = @_;
#    #only want an image for first col
#    return -1 if $colindex != 0;
#    
#    my $installed = $self->get_data()->[$item]->[1];
#    my $available = $self->get_data()->[$item]->[2];
#    #my $imgidx = ( $self->get_data()->[$item]->[7] ) ? 4 : 3;
#    #return $imgidx;
#    return -1;
#}

sub get_item_text {
    my($self, $item, $colindex) = @_;
    if($colindex != 1 && $colindex != 2) {
        return $self->get_data()->[$item]->[$colindex];
    } else {
        return '';
    }
}


#########################################################################################

package Citrus::Utils::Panel::Package::ListValidator;

#########################################################################################

use CP::Perl;
use CP::Wx::Validator;
use base qw(CP::Wx::Validator );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

# return a value that VData expects
sub GetWindowValue {
    my $self = shift;
    my $data = $self->GetWindow->GetControlData;
    return $data;
}

# set window data from VData Value
sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->SetControlData($newvalue);
}

1;
