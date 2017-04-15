#########################################################################################
# Package       CP::Wx::ListVirtual
# Description:  Virtual List Control
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ListVirtual.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ListVirtual;

#########################################################################################

use CP::Perl;
use Wx qw( :listctrl :bitmap wxMOD_SHIFT WXK_LEFT WXK_RIGHT WXK_UP WXK_DOWN WXK_SCROLL WXK_PAGEUP WXK_PAGEDOWN WXK_END WXK_HOME);
use Wx::Event qw( EVT_LIST_ITEM_SELECTED EVT_LIST_ITEM_DESELECTED EVT_CHAR EVT_LIST_COL_CLICK
                  EVT_LEFT_DOWN EVT_RIGHT_DOWN EVT_MIDDLE_DOWN EVT_LIST_KEY_DOWN);
                  
use CP::Constant qw( :constructor );
use CP::Wx::Event qw( :listvirtual );
use CP;

require CP::Wx::Control;
use base qw( Wx::ListCtrl CP::Wx::Control );

our @properties = qw( Sortable SortColumn SortDirection InternalData );

__PACKAGE__->create_both_accessors( @properties );
__PACKAGE__->create_dual_accessors( qw( cpmousedownflag ) );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_VALIDATED;

our $_cp_default_style = &Wx::wxLC_REPORT|&Wx::wxLC_VIRTUAL;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );
   
    $self->SetSortable(1);
    $self->SetSortColumn(0);
    $self->SetSortDirection(1);
    
    my $ilistsmall = Wx::ImageList->new(16,16);
    
    $ilistsmall->Add(CP::GetBitmapResource('image/default.png', wxBITMAP_TYPE_PNG));
    $ilistsmall->Add(CP::GetBitmapResource('image/dadown.png' , wxBITMAP_TYPE_PNG));
    $ilistsmall->Add(CP::GetBitmapResource('image/daup.png', wxBITMAP_TYPE_PNG));
    
    $self->AssignImageList($ilistsmall, wxIMAGE_LIST_SMALL);

    EVT_LIST_COL_CLICK( $self, $self, sub { shift->OnColumnClicked( @_ ); } );
    EVT_LEFT_DOWN($self, sub { shift->OnMouseDown( @_ ); } );
    EVT_RIGHT_DOWN($self, sub { shift->OnMouseDown( @_ ); } );
    EVT_MIDDLE_DOWN($self, sub { shift->OnMouseDown( @_ ); } );
    
    EVT_CHAR($self, sub { shift->OnKeyboardInput( @_ ); } );
    EVT_CP_VIRTUAL_KEYBOARD($self, $self, sub { shift->OnVirtualKeyboard( @_ ); } );
    
    EVT_LIST_ITEM_SELECTED($self, $self, sub { shift->OnItemSelected( @_ ); } );
    EVT_LIST_ITEM_DESELECTED($self, $self, sub { shift->OnItemDeselected( @_ ); } );
    
    return $self;
}

#-----------------------------------------------------------------------------------------------------------------
# Implement Wx::ListView Interface
#-----------------------------------------------------------------------------------------------------------------

sub GetNextSelected { return $_[0]->GetNextItem($_[1],wxLIST_NEXT_ALL, wxLIST_STATE_SELECTED); }
sub GetFirstSelected { return $_[0]->GetNextSelected(-1) }
sub Select { $_[0]->SetItemState($_[1], ( $_[2] ) ? wxLIST_STATE_SELECTED : 0, wxLIST_STATE_SELECTED ); }
sub Focus { $_[0]->SetItemState($_[1], wxLIST_STATE_FOCUSED, wxLIST_STATE_FOCUSED); $_[0]->EnsureVisible($_[1]); }
sub GetFocusedItem { $_[0]->GetNextItem(-1, wxLIST_NEXT_ALL, wxLIST_STATE_FOCUSED); }
sub IsSelected { $_[0]->GetItemState($_[1], wxLIST_STATE_SELECTED) != 0; }
sub SetColumnImage {
    my $listitem = Wx::ListItem->new;
    $listitem->SetMask(wxLIST_MASK_IMAGE);
    $listitem->SetImage($_[2]);
    $_[0]->SetColumn($_[1], $listitem);
}
sub ClearColumnImage { $_[0]->SetColumnImage($_[1], -1); }

#------------------ Extra Methods   
sub ClearFocus { $_[0]->SetItemState($_[0]->GetFocusedItem, 0, wxLIST_STATE_FOCUSED )}

#-----------------------------------------------------------------------------------------------------------------
# wxLC_VIRTUAL INTERFACE
#-----------------------------------------------------------------------------------------------------------------

sub OnGetItemAttr { $_[0]->GetDataTable->get_item_attribute($_[1]); }

sub OnGetItemColumnImage { $_[0]->GetDataTable->get_item_column_image($_[1], $_[2]); }

sub OnGetItemText { $_[0]->GetDataTable->get_item_text($_[1], $_[2]); }

#-----------------------------------------------------------------------------------------------------------------
# Overrides
#-----------------------------------------------------------------------------------------------------------------

sub HasFlag { $_[0]->SUPER::HasFlag( $_[1] ) || 0; }

#-----------------------------------------------------------------------------------------------------------------
# CUSTOM INTERFACE
#-----------------------------------------------------------------------------------------------------------------

sub OnColumnClicked {
    my($self, $event) = @_;
    $event->Skip(1);
    return if !$self->GetSortable;
    my $colnum = $event->GetColumn;
    if($colnum == $self->GetSortColumn) {
        $self->SetSortDirection( ($self->GetSortDirection == 1) ? 2 : 1 );
    } else {
        $self->SetSortColumn($colnum);
        $self->SetSortDirection(1);
    }
    $self->ResetHeaders;
    $self->SortData();
    $self->Refresh;
}

sub SetHeaders {
    my($self) = @_;
    $self->ClearAll;
    my @headers = $self->GetDataTable->get_column_headers;
    my @widths = $self->GetDataTable->get_column_widths;
    for (my $i = 0; $i < @headers; $i ++) {
        $self->InsertColumn($i, $headers[$i], wxLIST_FORMAT_LEFT, $widths[$i]);
    }
}

sub ResetHeaders {
    my($self) = @_;
    return if !$self->GetSortable;
    my @headers = $self->GetDataTable->get_column_headers;
    my @widths = $self->GetDataTable->get_column_widths;
    for (my $i = 0; $i < @headers; $i ++) {
        my $existing = $self->GetColumn($i);
        my $li = Wx::ListItem->new;
        if($i == $self->GetSortColumn) {
            $li->SetImage($self->GetSortDirection);
        } else {
            $li->SetImage(-1) if $existing->GetImage;
        }
        $li->SetText($headers[$i]);
        my $width = ( $existing ) ? $self->GetColumnWidth($i) : $widths[$i];
        $li->SetWidth($width);
        $self->SetColumn($i, $li);
    }
}

sub SetDataTable {
    my($self, $data) = @_;
    $self->SetInternalData($data);
    {
        my $ilist = $self->GetImageList(wxIMAGE_LIST_SMALL);
        my $icount = $ilist->GetImageCount;
        while( $icount > 3 ) {
            $ilist->Remove( $icount - 1);
            $icount = $ilist->GetImageCount;
        }
        for my $imgpath ( @{ $data->get_imagepaths } ) {
            $ilist->Add(CP::GetBitmapResource($imgpath, wxBITMAP_TYPE_PNG));
        }
    }
    # reset
    $self->UpdateWindowFromDataTable;
}

sub UpdateWindowFromDataTable {
    my $self = shift;
    $self->SetHeaders;    
    $self->SetItemCount( $self->GetInternalData->get_rowcount );
    $self->SortData;
    $self->ResetHeaders;
    $self->Refresh;
}

sub GetDataTable { $_[0]->GetInternalData; }

sub GetSelectedDataKeys {
    my $self = shift;
    my $data = $self->GetDataTable;
    my @items = ();
    my $item = $self->GetFirstSelected;
    while($item != -1) {
        push(@items, $item);
        $item = $self->GetNextSelected($item);
    }
    return $data->get_primarykeys_from_items(\@items);
}

sub ClearSelections {
    my $self = shift;
    my $clearcount = 0;
    my $item = $self->GetFirstSelected;
    while($item != -1) {
        $clearcount ++;
        $self->Select($item, 0);
        $item = $self->GetNextSelected($item);
    }
    return $clearcount;
}

sub SetSelectedKeys {
    my ($self, $keys) = @_;
    $self->ClearSelections;
    my $items = $self->GetDataTable->get_items_from_primary_keys($keys);
    for(@$items) { $self->Select($_, 1); }
}

sub SetSelectedItems {
    my ($self, $items) = @_;
    $self->ClearSelections;
    for(@$items) { $self->Select($_, 1); }
}

sub GetSelectedItems {
    my $self = shift;
    my @items = ();
    my $item = $self->GetFirstSelected;
    while($item != -1) {
        push(@items, $item);
        $item = $self->GetNextSelected($item);
    }
    return ( wantarray ) ? @items : \@items;
}

sub GetSelectedKeys {
    my $self = shift;
    my $items = $self->GetSelectedItems;
    my $keys = $self->GetDataTable->get_primarykeys_from_items($items);
    return ( wantarray ) ? @$keys : $keys;
}

sub SortData {
    my ($self, $retainselections) = @_;
    return if !$self->GetSortable;
    my $busy = Wx::BusyCursor->new;
    $retainselections = (defined($retainselections)) ? $retainselections : 1;
    my $selections = [];
    if($retainselections) {
        $selections = $self->GetSelectedDataKeys;
    }
    $self->GetDataTable->sort_items($self->GetSortColumn, $self->GetSortDirection );
    if($retainselections) {
        $self->SetSelectedKeys($selections);
    } else {
        $self->ClearSelections;
    }
}

sub GetPrimaryKeyForItem { $_[0]->GetDataTable->get_item_primarykey( $_[1] ); }
sub GetItemForPrimaryKey { $_[0]->GetDataTable->get_primarykey_item( $_[1] ); }

sub GetItemTextForPrimaryKey {
    my ($self, $pkey, $colindex) = @_;
    $colindex ||= 0;
    my $item = $self->GetDataTable->get_primarykey_item($pkey);
    $self->GetDataTable->get_item_text($item, $colindex);
}

sub GetItemTextForItem {
    my ($self, $item, $colindex) = @_;
    $colindex ||= 0;
    $self->GetDataTable->get_item_text($item, $colindex);
}

#---------------------------------
# Data Table
#---------------------------------


sub ExistsDataKey { $_[0]->GetDataTable->exists_key( $_[1] ); }

sub UpdateDataItems {
    my $self = shift;
    $self->SetItemCount( $self->GetDataTable->get_rowcount );
    $self->SortData(1);
    $self->Refresh;
}

sub AddDataItem {
    my $self = shift;
    $self->GetDataTable->add_item(@_);
    $self->ClearSelections;
    $self->UpdateDataItems;
    $self->EnsureVisible($self->GetDataTable->get_rowcount -1);
}

sub InsertDataItem {
    my $self = shift;
    $self->GetDataTable->insert_item(@_);
    $self->ClearSelections;
    $self->UpdateDataItems;
    $self->EnsureVisible(0);
}

sub MoveItemUp {
    my ($self, $item) = @_;
    my $newitem = $self->GetDataTable->move_item_up($item);
    return if $newitem == -1;
    $self->EnsureVisible($newitem);
    $self->Select($item, 0);
    $self->Select($newitem, 1);
    $self->Refresh;
}

sub MoveItemDown {
    my ($self, $item) = @_;
    my $newitem = $self->GetDataTable->move_item_down($item);
    return if $newitem == -1;
    $self->EnsureVisible($newitem);
    $self->Select($item, 0);
    $self->Select($newitem, 1);
    $self->Refresh;
}

sub RemoveDataKeys {
    my($self, @keys) = @_;
    my $items = $self->GetDataTable->get_items_from_primary_keys(\@keys);
    $self->RemoveDataItems( @$items );
}

sub RemoveDataItems {
    my ($self, @items) = @_;
    # MUST remove bottom up
    my @sorted = sort { $b <=> $a } @items;
    $self->ClearSelections;
    for ( @sorted ) {
        $self->GetDataTable->remove_item($_);
    }
    
    $self->UpdateDataItems;
}


#---------------------------------
# Selection Change Event Handling
#---------------------------------

sub _get_selected_key {
    my $self = shift;
    my $selectedkey = $self->GetSelectedItemCount . 'k' . $self->GetFirstSelected;
    return $selectedkey;
}

sub OnItemSelected {
    my($self, $event) = @_;
    $event->Skip(1);
    
    if(!$self->HasFlag(wxLC_SINGLE_SEL)) {
        my $previousitem = $self->cpmousedownflag;
        $self->cpmousedownflag(-1);
        return if ($self->GetFirstSelected == $previousitem);
    }
        
    my $newevent = CP::Wx::Event::VirtualSelection->new($self->GetId);
    $self->AddPendingEvent($newevent);
}

sub OnItemDeselected {
    my($self, $event) = @_;
    $event->Skip(1);   
    my $newevent = CP::Wx::Event::VirtualSelection->new($self->GetId);
    $self->AddPendingEvent($newevent);
}

sub OnMouseDown {
    my($self, $event) = @_;
    $event->Skip(1);
    
    $self->cpmousedownflag(-1);

    my($item, $flags) = $self->HitTest( $event->GetPosition );
    
    if($item == &Wx::wxNOT_FOUND) {
        # make deselection work
        if($self->ClearSelections) {
            if(!$self->HasFlag(wxLC_SINGLE_SEL)) {
                my $newevent = Wx::CommandEvent->new( cpEVT_ID_VIRTUAL_KEYBOARD, $self->GetId );
                $newevent->SetString($self->_get_selected_key);
                $self->AddPendingEvent($newevent);
            }
        }
        return;
    }
    
    return if $self->HasFlag(wxLC_SINGLE_SEL);
    
    # suppress spurious item selection events on multiple clicks
    
    if(   ( $self->GetSelectedItemCount == 1 )
       && ( $self->IsSelected($item) )
       ) {
        $self->cpmousedownflag($item);
    } else {
        $self->cpmousedownflag(-1);
    }
    
    # If Mouse Action may result in a multiple selection,
    # we need to raise an event
    
    if($event->ShiftDown && $event->LeftDown ) {
        my $newevent = CP::Wx::Event::VirtualSelection->new($self->GetId);
        $self->AddPendingEvent($newevent);
    }
    
    return;
}

sub OnKeyboardInput {
    my($self, $event) = @_;
    $event->Skip(1);
    return if $self->HasFlag(wxLC_SINGLE_SEL);
    
    given( $event->GetKeyCode ) {
        when( [ WXK_LEFT, WXK_RIGHT, WXK_UP, WXK_DOWN, WXK_SCROLL, WXK_PAGEUP, WXK_PAGEDOWN, WXK_END, WXK_HOME ] ) {
            my $modifiers = $event->GetModifiers;
            if($modifiers == wxMOD_SHIFT) {
                my $newevent = Wx::CommandEvent->new( cpEVT_ID_VIRTUAL_KEYBOARD, $self->GetId );
                $newevent->SetString($self->_get_selected_key);
                $self->AddPendingEvent($newevent);
            }
        }
        default {
            # do nothing
        }
    }
}

sub OnVirtualKeyboard {
    my($self, $event) = @_;
    if($event->GetString ne $self->_get_selected_key) {
        my $newevent = CP::Wx::Event::VirtualSelection->new($self->GetId);
        $self->AddPendingEvent($newevent);
    }
}


#########################################################################################

package CP::Wx::ListVirtual::DataTable;

#########################################################################################

use strict;
use warnings;
use CP::Class;
use base qw( CP::Class );
use Wx;
use feature qw( switch );
use CP::Constant qw( :controls );
use CP::Language;
use Carp;

our $VERSION = '0.10';

__PACKAGE__->create_both_accessors(
    qw( internal_data headertext headerwidth
        attributes imagepaths imageoffset attrcol
        primarykeyindex sortmethod columncount
     ) );

 #Example Creation
 #
 #data row contains the following info
 #
 #primarykey  = $data->[colcount]
 #attribindex = $data->[colcount] + 1
 #imageindex  = $data->[colindex + 2 + colcount]
 #
 #zero,one,two,primary, attrib,-1,-1,-1
 #
 #my $data = CP::Wx::ListVirtual::DataTable->new(
 #  columncount      => 3,
 #  data             => [  ],
 #  headertext       => ['Column1', 'Column2', 'Column3'],
 #  headerwidth      => [ 100,100,100],
 #  sortmethod       => [ n,n,n ],
 #  imagepaths       => ['path/to/image0.png', 'path/to/image1.png', 'path/to/image1.png' ],
 #  attributes       => [],
 #);

sub new {
    my ($class, %parms)  = @_;
    $parms{columncount} = 0 if not defined($parms{columncount});
    $parms{headertext} = [] if not defined($parms{headertext});
    $parms{headerwidth} = [] if not defined($parms{headerwidth});
    $parms{imagepaths} = [] if not defined($parms{imagepaths});
    $parms{attributes} = [] if not defined($parms{attributes});
    $parms{imageoffset}  = $parms{columncount} + 2;
    $parms{sortmethod}   = [] if not defined($parms{sortmethod});
    $parms{attrcol}  = $parms{columncount} + 1;
    $parms{primarykeyindex} = {};
    if($parms{data}) {
        $parms{internal_data} = $parms{data};
        delete $parms{data};
    } else {
        $parms{internal_data} = [];
    }
    my $self = $class->SUPER::new(\%parms);
    
    $self->_reset_primarykeyindex;
    return $self;
}

#---------------------------------------------------------------------------------------
# Data Interface
#---------------------------------------------------------------------------------------

sub add_item {
    my($self, $dataref, $pkey, $attribidx, $imageref, @extra) = @_;
    my $data = [ [ $dataref, $pkey, $attribidx, $imageref, @extra ] ];
    $self->add_items($data);
}

sub add_items {
    my($self, $data) = @_;
    my $keyindex = $self->get_primarykeyindex;
    for my $row ( @$data ) {
        my( $dataref, $pkey, $attribidx, $imageref, @extra) = @$row;
        croak(t('An item already exists in the list with primary key %s', $pkey)) if(exists($keyindex->{$pkey}));
        $imageref = $self->_mangle_imageref( $imageref );
        my @dataarray = ( @$dataref, $pkey, $attribidx, @$imageref, @extra );
        push( @{ $self->get_data }, \@dataarray );
        my $newindex = $self->get_rowcount -1;
        $keyindex->{$pkey} = $newindex;
    }
}

sub exists_key {
    my($self, $pkey) = @_;
    return exists($self->get_primarykeyindex->{$pkey});
}

sub remove_primary_key {
    my($self, $pkey) = @_;
    croak(t('No item exists in the list with primary key %s', $pkey))
        if(not exists($self->get_primarykeyindex->{$pkey}));
    my $itidx = $self->get_primarykeyindex->{$pkey};
    $self->remove_item($itidx);
}

sub remove_item {
    my($self, $item) = @_;
    splice(@{ $self->get_data }, $item, 1);
    $self->_reset_primarykeyindex;
}

sub insert_item {
    my($self, $dataref, $pkey, $attribidx, $imageref, @extra) = @_;
    my $data = [ [ $dataref, $pkey, $attribidx, $imageref, @extra ] ];
    $self->insert_items($data);
}

sub _mangle_imageref {
    my($self, $imageref) = @_;
    my $defaultidx = -1;
    my $cols = $self->get_columncount;
    $imageref = [] if not defined($imageref);
    for (my $i = @$imageref; $i < $cols; $i++) {
        $imageref->[$i] = $defaultidx;
    }
    return $imageref;
}

sub insert_items {
    my($self, $data) = @_;
    my $keyindex = $self->get_primarykeyindex;
    for my $row ( @$data ) {
        my( $dataref, $pkey, $attribidx, $imageref, @extra) = @$row;
        croak(t('An item already exists in the list with primary key %s', $pkey)) if(exists($keyindex->{$pkey}));
        $imageref = $self->_mangle_imageref( $imageref );
        my @dataarray = ( @$dataref, $pkey, $attribidx, @$imageref, @extra );
        unshift( @{ $self->get_data }, \@dataarray );
        $keyindex->{$pkey} = 0;
    }
    $self->_reset_primarykeyindex;
}

sub get_data { $_[0]->get_internal_data; }

sub set_data { $_[0]->set_internal_data( $_[1] ); $_[0]->_reset_primarykeyindex; }

sub move_item_up {
    my($self, $item) = @_;
    return -1 if( $item <= 0 );
    my $idx1 = $item - 1;
    my $idx2 = $item;
    $self->swap_items($idx1, $idx2);
    return $idx1;
}

sub move_item_down {
    my($self, $item) = @_;
    return -1 if( $item < 0 );
    my $maxindex = $self->get_rowcount -1;
    return -1 if $item >= $maxindex;
    my $idx1 = $item;
    my $idx2 = $item + 1;
    $self->swap_items($idx1, $idx2);
    return $idx2
}

sub move_item_top {
    my($self, $item) = @_;
    return if( $item <= 0 );
    my $idx1 = 0;
    my $idx2 = $item;
    $self->swap_items($idx1, $idx2);
}

sub move_item_bottom {
    my($self, $item) = @_;
    return if( $item < 0 );
    my $maxindex = $self->get_rowcount -1;
    return if $item >= $maxindex;
    my $idx1 = $item;
    my $idx2 = $maxindex;
    $self->swap_items($idx1, $idx2);
}

sub swap_items {
    my( $self, $index1, $index2 ) = @_;
    my $maxindex = $self->get_rowcount -1;
    
    for my $idx ( $index1, $index2) {
        return unless $idx >= 0;
        return unless $idx <= $maxindex;
    }
    
    my $key1 = $self->get_item_primarykey( $index1 );
    my $key2 = $self->get_item_primarykey( $index2 );
    
    my $row1 = $self->get_data->[$index1];
    my $row2 = $self->get_data->[$index2];
    
    splice(@{ $self->get_data }, $index1, 1, ($row2) );
    splice(@{ $self->get_data }, $index2, 1, ($row1) );
    
    # swap indexes
    $self->get_primarykeyindex->{$key1} = $index2;
    $self->get_primarykeyindex->{$key2} = $index1;
    
}

sub enum_data {
    my $self = shift;
    return @{ $self->get_data };
}

#---------------------------------------------------------------------------------------
# wxLC_VIRTUAL Interface
#---------------------------------------------------------------------------------------

sub get_item_attribute {
    my($self, $item) = @_;
    if(defined(my $attr = $self->get_data()->[$item]->[$self->get_attrcol])) {
        return $self->get_attributes->[$attr];
    } else {
        return Wx::ListItemAttr->new();
    }
}

sub get_item_text {
    my($self, $item, $colindex) = @_;
    return $self->get_data()->[$item]->[$colindex];   
}

sub get_item_column_image {
    my($self, $item, $colindex) = @_;
    my $imgidx = $self->get_data()->[$item]->[$colindex + $self->get_imageoffset];
    $imgidx = -1 if not defined $imgidx;
    return ( $imgidx == -1 ) ? $imgidx : $imgidx + 3;
}

#---------------------------------------------------------------------------------------
# Column Header Interface
#---------------------------------------------------------------------------------------

sub get_column_text {
    my($self, $colindex) = @_;
    return $self->get_headertext->[$colindex];
}

sub get_column_width {
    my($self, $colindex) = @_;
    return $self->get_headerwidth->[$colindex];
}

sub get_column_headers {
    @{ $_[0]->get_headertext };
}

sub get_column_widths {
    @{ $_[0]->get_headerwidth };
}

sub get_column_sortmethod {
    my($self, $colindex) = @_;
    return $self->get_sortmethod->[$colindex];
}

#---------------------------------------------------------------------------------------
# Item Row Interface
#---------------------------------------------------------------------------------------

sub get_item_object {
    my($self, $item) = @_;
    return( CP::Wx::ListVirtual::Item->new($self, $item) );
}

sub get_item_primarykey {
    my ($self, $item) = @_;
    return (exists($self->get_data()->[$item]->[$self->get_columncount] ) )
        ? $self->get_data()->[$item]->[$self->get_columncount]
        : undef;
}

sub get_primarykey_item {
    my($self,$pkey) = @_;
    return (exists($self->get_primarykeyindex->{$pkey} ) )
        ? $self->get_primarykeyindex->{$pkey}
        : undef;

}

#---------------------------------------------------------------------------------------
# Action Interface
#---------------------------------------------------------------------------------------

sub sort_items {
    my($self, $col, $direction) = @_;
    my $sortmeth = $self->get_column_sortmethod($col);
    given ( $sortmeth ) {
        when( [ CP_COLSORT_INSENSITIVE ] ) {
            if($direction == 1) {
                my @sorted = sort { lc($a->[$col]) cmp lc($b->[$col]) } @{ $self->get_data };
                $self->set_data(\@sorted);
            } else {
                my @sorted = sort { lc($b->[$col]) cmp lc($a->[$col]) } @{ $self->get_data };
                $self->set_data(\@sorted);
            }
        }
        when( [ CP_COLSORT_SENSITIVE ] ) {
            if($direction == 1) {
                my @sorted = sort { $a->[$col] cmp $b->[$col] } @{ $self->get_data };
                $self->set_data(\@sorted);
            } else {
                my @sorted = sort { $b->[$col] cmp $a->[$col] } @{ $self->get_data };
                $self->set_data(\@sorted);
            }
        }
        when( [ CP_COLSORT_NUMERIC ] ) {
            if($direction == 1) {
                my @sorted = sort { $a->[$col] <=> $b->[$col] } @{ $self->get_data };
                $self->set_data(\@sorted);
            } else {
                my @sorted = sort { $b->[$col] <=> $a->[$col] } @{ $self->get_data };
                $self->set_data(\@sorted);
            }
        }
        default {
            croak(t('Unknown Comparison Operator'));
        }
    }

    # setup index again
    $self->_reset_primarykeyindex;
}

sub get_rowcount { scalar @{ $_[0]->get_data }; }

sub get_primarykeys_from_items {
    my($self, $items) = @_;
    my @pkeys = ();
    for my $item (@$items) {
        push(@pkeys, $self->get_item_primarykey($item) );
    }
    return \@pkeys;
}

sub get_items_from_primary_keys {
    my($self, $pkkeys) = @_;
    my @items = ();
    for (@$pkkeys) {
        push(@items, $self->get_primarykeyindex->{$_});
    }
    return \@items;
}

#---------------------------------------------------------------------------------------
# Internal Interface
#---------------------------------------------------------------------------------------

sub _reset_primarykeyindex {
    my $self = shift;
    my $newindex = {};
    for (my $i = 0; $i < $self->get_rowcount; $i++) {
        my $pkey = $self->get_item_primarykey($i);
        $newindex->{$pkey} = $i;
    }
    $self->set_primarykeyindex($newindex);
}

#########################################################################################

package CP::Wx::ListVirtual::Item;

#########################################################################################

use strict;
use warnings;
use Exporter;
use base qw( Exporter );

sub new {
    my ($class, $parent, $item) = @_;
    my $self = bless {}, $class;
    $self->{parent} = $parent;
    $self->{item} = $item;
    return $self;
}

sub get_primarykey {
    my ($self) = @_;
    return $self->{parent}->get_item_primarykey($self->{item});
}

sub get_text {
    my( $self, $colindex ) = @_;
    return $self->{parent}->get_item_text($self->{item}, $colindex);
}

sub get_attribute {
    my( $self ) = @_;
    return $self->{parent}->get_item_attribute($self->{item});
}

sub get_image {
    my( $self, $colindex ) = @_;
    return $self->{parent}->get_item_column_image($self->{item}, $colindex);
}


1;
