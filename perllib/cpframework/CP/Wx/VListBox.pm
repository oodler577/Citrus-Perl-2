#########################################################################################
# Package       CP::Wx::VListBox
# Description:  Frame
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: VListBox.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::VListBox;

#########################################################################################

use strict;
use warnings;
use Wx qw(:brush :font :pen :dc :colour :misc);
use CP::Wx::Control;
use base qw( Wx::PlVListBox CP::Wx::Control );
use CP::Constant qw( :constructor );
use Storable;

my $_cp_constructor_type = CP_CONSTRUCTOR_STANDARD;
my $_cp_default_style    = 0;

our @accessors = qw ( controldata VData VDataField VIndexName );

__PACKAGE__->create_both_accessors( @accessors );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );
                                         
    $self->set_controldata([]);
    $self->SetValidator(CP::Wx::VListBox::Validator->new($self->GetVData, $self->GetVDataField));
    $self->{_pkey_index} = {};
    return $self;
}

sub SetControlData {
    my($self, $controldata) = @_;
    $self->set_controldata($controldata);
    $self->_refresh_item_count(1);
}

sub GetControlData {
    my $self = shift;
    return $self->get_controldata;
}

sub get_rowcount {
    my $self = shift;
    my $cdata = $self->get_controldata;
    scalar @$cdata;
}

sub _refresh_item_count {
    my $self = shift;
    my $skiprefresh = shift || 0;
    my $newcount = $self->get_rowcount;
    $self->SetItemCount($newcount);
    $self->_refresh_pkey_index;
    $self->Refresh if !$skiprefresh;
}

sub _refresh_pkey_index {
    my $self = shift;
    my $indexname = $self->GetVIndexName;
    $self->{_pkey_index} = {};
    my $rowcount = $self->get_rowcount;
    for (my $i = 0; $i < $rowcount; $i++) {
        my $indexval = $self->get_controldata->[$i]->{$indexname};
        $self->{_pkey_index}->{$indexval} = $i;
    }
}

sub GetSelectedKeys {
    my $self = shift;
    my @selections = ();
    if( $self->HasMultipleSelection() ) {
        my ($itemindex, $listcookie) = $self->GetFirstSelected();
        while( defined($itemindex) && ($itemindex != -1) ) {
            my $pkey = $self->GetPKeyForItem( $itemindex );
            push @selections, $pkey;
            ($itemindex, $listcookie) = $self->GetNextSelected($listcookie);
        }
    } else {
        my $itemindex = $self->GetSelection;
        if( defined($itemindex) && ($itemindex != -1) ) {
            my $pkey = $self->GetPKeyForItem( $itemindex );
            push @selections, $pkey;
        }
    }
    return @selections;
}

sub SetSelectedKeys {
    my($self, @selections) = @_;
    if( $self->HasMultipleSelection() ) {
        $self->DeselectAll;
        for my $pkey( @selections ) {
            my $itemindex = $self->GetItemForPKey( $pkey );
            $self->Select($itemindex, 1) if defined($itemindex);
        }
    } else {
        $self->SetSelection(-1);
        if( scalar @selections ) {
            my $itemindex = $self->GetItemForPKey( $selections[0] );
            $self->SetSelection($itemindex) if defined($itemindex);
        }
    }
}

sub GetPKeyForItem {
    my ($self, $itemindex) = @_;
    my $indexname = $self->GetVIndexName;
    return (exists($self->get_controldata->[$itemindex])) ? $self->get_controldata->[$itemindex]->{$indexname} : undef;
}

sub GetItemForPKey {
    my ($self, $pkey) = @_;
    my $indexname = $self->GetVIndexName;
    return  (exists($self->{_pkey_index}->{$pkey})) ? $self->{_pkey_index}->{$pkey} : undef;
}

sub GetItemDataForPKey {
    my ($self, $pkey, $getreference) = @_;
    $getreference ||= 0;
    my $itemindex =  (exists($self->{_pkey_index}->{$pkey})) ? $self->{_pkey_index}->{$pkey} : undef;
    return undef if !defined($itemindex);
    return ( $getreference ) ? $self->GetItemDataReference($itemindex) : $self->GetItemData($itemindex);
}

sub GetItemData {
    my ($self, $itemindex) = @_;
    return Storable::dclone( $self->get_controldata->[$itemindex] );
}

sub GetItemDataReference {
    my ($self, $itemindex) = @_;
    return $self->get_controldata->[$itemindex];
}

sub AppendItem {
    my ($self, $itemdata) = @_;
    push( @{ $self->get_controldata }, $itemdata);
    $self->_refresh_item_count;
}

sub InsertItem {
    my ($self, $itemdata) = @_;
    unshift( @{ $self->get_controldata }, $itemdata);
    $self->_refresh_item_count;
}

sub RemoveItem{
    my ($self, $itemindex) = @_;
    my @data =  @{ $self->get_controldata };
    splice(@{ $self->get_controldata }, $itemindex, 1);
    $self->_refresh_item_count;
}

sub MoveItemUp {
    my($self, $item) = @_;
    return -1 if( $item <= 0 );
    my $idx1 = $item - 1;
    my $idx2 = $item;
    $self->_swap_items($idx1, $idx2);
    
    return $idx1;
}

sub MoveItemDown {
    my($self, $item) = @_;
    return -1 if( $item < 0 );
    my $maxindex = $self->get_rowcount -1;
    return -1 if $item >= $maxindex;
    my $idx1 = $item;
    my $idx2 = $item + 1;
    $self->_swap_items($idx1, $idx2);
    
    return $idx2
}

sub _swap_items {
    my( $self, $index1, $index2 ) = @_;
    my $maxindex = $self->get_rowcount -1;
    
    # get selected $pkeys
    my @selections = $self->GetSelectedKeys;        
    
    for my $idx ( $index1, $index2) {
        return unless $idx >= 0;
        return unless $idx <= $maxindex;
    }
    
    my $row1 = $self->get_controldata->[$index1];
    my $row2 = $self->get_controldata->[$index2];
    
    splice(@{ $self->get_controldata }, $index1, 1, ($row2) );
    splice(@{ $self->get_controldata }, $index2, 1, ($row1) );
    
    $self->_refresh_pkey_index;
    
    $self->SetSelectedKeys( @selections );
    $self->Refresh;
}

#----------------------------------------------------------
# Overlaodable Drawing Routines
#----------------------------------------------------------

#sub OnMeasureItem {
#    my( $self, $item ) = @_;
#
#    return $height;
#}

#sub OnDrawItem {
#    my( $self, $dc, $rect, $item ) = @_;
#}

#sub EstimateTotalHeight {
#    my $self = shift;
#    ..called when estimating control height (GetBestSize etc)
#    return $estimatedfullheight
#}

#sub OnDrawSeparator {
#    my( $self, $dc, $rect, $item ) = @_;
#    # can change $rect here and affect
#    OnDrawItem
#}

#sub OnDrawBackground {
#    my( $self, $dc, $rect, $item ) = @_;
#    
#}

#########################################################################################

package CP::Wx::VListBox::Validator;

#########################################################################################
use strict;
use warnings;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator );
use Storable;

sub new { shift->SUPER::new( @_ ); }

# return a value that VData expects
sub GetWindowValue {
    my $self = shift;
    my $data = $self->GetWindow->GetControlData;
    return $data;
}

# set window data from VData Value
sub SetWindowValue {
    my($self, $newvalue) = @_;
    $self->GetWindow->SetControlData(Storable::dclone($newvalue));
}

1;
