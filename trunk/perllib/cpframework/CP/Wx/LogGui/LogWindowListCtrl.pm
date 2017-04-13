#########################################################################################
# Package       CP::Wx::LogGui::LogWindowListCtrl
# Description:  Display Logs In ListCtrl
# Created       Mon Apr 18 02:14:15 2011
# SVN Id        $Id: LogWindowListCtrl.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::LogGui::LogWindowListCtrl;

#########################################################################################

use strict;
use warnings;
use Wx qw( :listctrl :misc :window :id :imagelist);
use CP::Wx::LogGui qw( :all );
use Wx::ArtProvider qw( :artid :clientid );
use Wx::Event qw( EVT_LIST_ITEM_SELECTED );

sub CreateLogControl {
    my($parent, $logbuffer, $logstatus) = @_;
    
    my $listctrl = Wx::ListCtrl->new($parent, wxID_ANY,
                                wxDefaultPosition, [-1, 150],
                                wxSUNKEN_BORDER |
                                wxLC_REPORT |
                                wxLC_NO_HEADER |
                                wxLC_SINGLE_SEL);
    
    $listctrl->InsertColumn(0,'Log Level');
    $listctrl->InsertColumn(1,'Message');
    $listctrl->InsertColumn(2,'Time');
    
    my $iconsize = 16;
    
    my $imagelist = Wx::ImageList->new($iconsize, $iconsize);

    my @icontypes = (
        wxART_ERROR,
        wxART_WARNING,
        wxART_INFORMATION
    );
    
    my $iconsloaded = 1;

    for my $itype ( @icontypes ) {
        my $bitmap = Wx::ArtProvider::GetBitmap($itype, wxART_MESSAGE_BOX, Wx::Size->new($iconsize,$iconsize) );
        
        if(!$bitmap->Ok) {
            $iconsloaded = 0;
            last;
        }

        $imagelist->Add($bitmap);
    }

    $listctrl->AssignImageList($imagelist, wxIMAGE_LIST_SMALL);
    
    my $timeformat = "%c";
        
    my $itemindex = 0;
    for my $logline ( @$logbuffer ) {
        
        my $imgidx;
        
        if ( $iconsloaded ) {
            if( $logline->[0] <= cpLOGLEVEL_Error ) {
                $imgidx = 0;
            } elsif(  $logline->[0] == cpLOGLEVEL_Warning ) {
                $imgidx = 1;
            } else {
                default:
                $imgidx = 2;
            }
        }  else  {
            $imgidx = -1;
        }
        
        my $logtext = cpLOGLEVEL_TO_TEXT($logline->[0]);
        
        $listctrl->InsertImageStringItem( $itemindex, $logtext, $imgidx );
        $listctrl->SetItem($itemindex, 1, Wx::GetTranslation($logline->[1]) );
        $listctrl->SetItem($itemindex, 2, _time_format( $logline->[2] ) );
    }
    
    $listctrl->SetColumnWidth(0, wxLIST_AUTOSIZE);
    $listctrl->SetColumnWidth(1, wxLIST_AUTOSIZE);
    $listctrl->SetColumnWidth(2, wxLIST_AUTOSIZE);
    
    EVT_LIST_ITEM_SELECTED( $listctrl, $listctrl,
        sub {
            my($listself, $event) = @_;
            $listself->SetItemState( $event->GetIndex(), 0, wxLIST_STATE_SELECTED);   
        }
    );
    
    return $listctrl;
}

sub _time_format {
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime($_[0]);
    return sprintf("%02d:%02d:%02d", $hour, $min, $sec);
}


1;
