#########################################################################################
# Package       CP::Wx::Controls
# Description:  Multiple Controls
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Controls.pm 11 2013-04-02 22:36:51Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

use CP::Perl;
use Wx;

require CP::Wx::Window;
require CP::Wx::Control;
require CP::Wx::BitmapButton;
require CP::Wx::BitmapComboBox;
require CP::Wx::Button;
require CP::Wx::CheckBox;
require CP::Wx::Choice;
require CP::Wx::Choicebook;
require CP::Wx::ComboBox;
require CP::Wx::Common;
require CP::Wx::Dialog;
require CP::Wx::Frame;
require CP::Wx::Gauge;
require CP::Wx::Grid;
require CP::Wx::Listbook;
require CP::Wx::ListCtrl;
require CP::Wx::ListView;
require CP::Wx::Notebook;
require CP::Wx::OwnerDrawnComboBox;
require CP::Wx::Panel;
require CP::Wx::RadioBox;
require CP::Wx::SearchCtrl;
require CP::Wx::SpinButton;
require CP::Wx::SpinCtrl;
require CP::Wx::SplitterWindow;
require CP::Wx::StaticBitmap;
require CP::Wx::StaticText;
require CP::Wx::TextCtrl;
require CP::Wx::Toolbook;
require CP::Wx::Treebook;
require CP::Wx::TreeCtrl;

if( &Wx::wxVERSION >= 2.009 ) {
    require CP::Wx::RearrangeCtrl;
    require CP::Wx::RearrangeList;
}

1;
