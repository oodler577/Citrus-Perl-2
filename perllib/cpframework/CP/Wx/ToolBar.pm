#########################################################################################
# Package       CP::Wx::ToolBar
# Description:  ToolBarTemplate
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: ToolBar.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::ToolBar;

#########################################################################################

use CP::Perl;
use Wx qw( :toolbar :id :misc :bitmap );
use CP::Wx::Control;
use base qw( Wx::ToolBar CP::Wx::Control );
use Wx::Event qw( EVT_TOOL EVT_UPDATE_UI );
use CP;

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD;

our $_cp_default_style = wxTB_FLAT|wxTB_HORIZONTAL|wxTB_3DBUTTONS;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );

    $self->SetToolBitmapSize( [16,16 ] );
    return $self;
}

sub add_tool_button {
    my ($self, $toollabel, $tooltip, $longhelp, $livebitmap, $greybitmap, $coderef, $uiref) = @_;
    my $toolid = Wx::NewId;
    my $livebutton = CP::GetBitmapResource( $livebitmap, wxBITMAP_TYPE_PNG);
    my $greybutton = CP::GetBitmapResource( $greybitmap, wxBITMAP_TYPE_PNG);
    my $newtool = $self->AddTool($toolid, $toollabel, $livebutton, $greybutton, wxITEM_NORMAL, $tooltip, $longhelp);
    my $parent = $self->GetParent;
    EVT_TOOL($parent, $toolid, $coderef);
    EVT_UPDATE_UI($parent, $toolid, $uiref);
    return $toolid;
}

sub add_separator { $_[0]->AddSeparator; }

1;
