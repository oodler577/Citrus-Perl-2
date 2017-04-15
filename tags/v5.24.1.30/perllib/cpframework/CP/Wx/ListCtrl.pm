#########################################################################################
# Package       CP::Wx::ListCtrl
# Description:  Wx::ListCtrl
# Created       Tue Apr 02 17:02:45 2013
# SVN Id        $Id: ListCtrl.pm 10 2013-04-02 22:23:24Z Mark Dootson $
# Copyright:    Copyright (c) 2013 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ListCtrl;

#########################################################################################

use CP::Perl;
use Wx;
use CP::Constant;
use CP;
use base qw( Wx::ListCtrl CP::Wx::Control );
use Wx qw( :listctrl );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD |
                            &CP::Constant::CP_CONSTRUCTOR_VALIDATED;

our $_cp_default_style = &Wx::wxLC_REPORT;

sub new {
    my $class = shift;
    $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                              ->_cpwx_self_init(  @_ , $_cp_constructor_type );
}

# Implement ListView interface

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

1;
