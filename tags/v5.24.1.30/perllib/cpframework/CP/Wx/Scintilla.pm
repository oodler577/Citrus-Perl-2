#########################################################################################
# Package       CP::Wx::Scintilla
# Description:  Wx::Scintilla
# Created       Fri Mar 30 03:09:33 2012
# SVN Id        $Id: Scintilla.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################
package CP::Wx::Scintilla;
use Wx;
use Wx::Scintilla;

#########################################################################################

package CP::Wx::ScintillaTextCtrl;

#########################################################################################

use CP::Perl;
use Wx qw( :id :window :misc :stc :font wxLayout_LeftToRight );
use Wx::Event qw(EVT_STC_UPDATEUI );
use CP::Constant qw( :constructor );
require CP::Wx::Control;
use base qw( Wx::ScintillaTextCtrl CP::Wx::Control );

our @properties = qw( ShowLineNumbers );

__PACKAGE__->create_both_accessors( @properties );

our $_cp_constructor_type = &CP::Constant::CP_CONSTRUCTOR_STANDARD;

our $_cp_default_style = &Wx::wxVSCROLL|&Wx::wxHSCROLL|&Wx::wxWANTS_CHARS;

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( $class->_cpwx_super_args( @_ , $_cp_constructor_type, $_cp_default_style ))
                                         ->_cpwx_self_init(  @_ , $_cp_constructor_type );

    EVT_STC_UPDATEUI($self, $self, sub { shift->OnEvtCheckUIUpdate( @_ ) } );
    return $self;
}

sub OnEvtCheckUIUpdate {
	my ($self, $event) = @_;
	$event->Skip(1);
}

sub AddText {
	my($self, $text) = @_;
	utf8::upgrade($text);
	$self->SUPER::AddText($text);
	if($self->GetShowLineNumbers) {
		my $lines = $self->GetLineCount;
		my $width = $self->TextWidth(wxSTC_STYLE_LINENUMBER, $lines . ' ');
		$self->SetMarginWidth(0, $width);
	}
}

sub _get_platformfont {
	my $self = shift;
	return ( Wx::wxMAC() )
		? Wx::Font->new( 12, wxMODERN, wxNORMAL, wxNORMAL, 0, 'Monaco' )
		: Wx::Font->new( 10, wxTELETYPE, wxNORMAL, wxNORMAL);
}

sub set_format_perl {
    my $self = shift;
	$self->SetShowLineNumbers(1);
    $self->StyleSetFont( wxSTC_STYLE_DEFAULT, $self->_get_platformfont );
	$self->StyleClearAll();
    $self->SetEOLMode( wxSTC_EOL_LF ); # unix style always
	$self->StyleSetForeground( wxSTC_PL_DEFAULT,            Wx::Colour->new(   80,   80,  80 ) );
	$self->StyleSetForeground( wxSTC_PL_ERROR,              Wx::Colour->new( 255,   0,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_COMMENTLINE,        Wx::Colour->new(   0, 127,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_POD,                Wx::Colour->new( 127, 127, 127 ) );
	$self->StyleSetForeground( wxSTC_PL_NUMBER,             Wx::Colour->new(   0, 127, 127 ) );
	$self->StyleSetForeground( wxSTC_PL_WORD,               Wx::Colour->new(   80,   80, 80 ) );
	$self->StyleSetForeground( wxSTC_PL_STRING,             Wx::Colour->new( 192,   0,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_CHARACTER,          Wx::Colour->new( 127,   0,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_PUNCTUATION,        Wx::Colour->new(   0,   0,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_PREPROCESSOR,       Wx::Colour->new( 127, 127, 127 ) );
	$self->StyleSetForeground( wxSTC_PL_OPERATOR,           Wx::Colour->new(   0,   0,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_IDENTIFIER,         Wx::Colour->new(   40,   40, 192 ) );
	$self->StyleSetForeground( wxSTC_PL_SCALAR,             Wx::Colour->new( 64,   32,  64 ) );
	$self->StyleSetForeground( wxSTC_PL_ARRAY,              Wx::Colour->new(  128, 128, 64 ) );
    $self->StyleSetForeground( wxSTC_PL_HASH,               Wx::Colour->new(  128, 64, 128 ) );
    $self->StyleSetForeground( wxSTC_PL_SYMBOLTABLE,        Wx::Colour->new(   64,   64, 64 ) );
    $self->StyleSetForeground( wxSTC_PL_VARIABLE_INDEXER,   Wx::Colour->new(   0,   0, 0 ) );
	$self->StyleSetForeground( wxSTC_PL_REGEX,              Wx::Colour->new( 220, 127,   0 ) );
	$self->StyleSetForeground( wxSTC_PL_REGSUBST,           Wx::Colour->new( 220, 127,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_LONGQUOTE,          Wx::Colour->new( 255,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_BACKTICKS,          Wx::Colour->new(   0,   0,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_DATASECTION,        Wx::Colour->new( 255,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_HERE_DELIM,         Wx::Colour->new( 255,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_HERE_Q,             Wx::Colour->new( 127,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_HERE_QQ,            Wx::Colour->new( 192,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_HERE_QX,            Wx::Colour->new(   0,   0,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_STRING_Q,           Wx::Colour->new( 127,   0,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_STRING_QQ,          Wx::Colour->new( 192,   0,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_STRING_QX,          Wx::Colour->new(   0,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_PL_STRING_QR,          Wx::Colour->new( 255, 127,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_STRING_QW,          Wx::Colour->new( 127,   0,   0 ) );
    $self->StyleSetForeground( wxSTC_PL_POD_VERB,           Wx::Colour->new( 127,   0, 127 ) );
	$self->StyleSetForeground( wxSTC_STYLE_LINENUMBER,      Wx::Colour->new( 150,   150, 150 ) );
	$self->StyleSetBackground( wxSTC_STYLE_LINENUMBER,      Wx::Colour->new( 245,   245, 245 ) );
	$self->StyleSetItalic( wxSTC_PL_COMMENTLINE, 1 );
    $self->StyleSetItalic( wxSTC_PL_POD, 1 );
    $self->StyleSetItalic( wxSTC_PL_POD_VERB, 1 );
	
	$self->SetLexer(wxSTC_LEX_PERL);
	$self->SetLayoutDirection(wxLayout_LeftToRight);
	
	$self->SetMarginLeft(0);
    $self->SetMarginRight(0);
    $self->SetMarginWidth(0, 0);
    $self->SetMarginWidth(1, 0);
    $self->SetMarginWidth(2, 5);
    $self->SetMarginType(0,wxSTC_MARGIN_NUMBER);
    
}

sub set_format_patch {
    my $self = shift;
	$self->SetShowLineNumbers(0);
    $self->StyleSetFont( wxSTC_STYLE_DEFAULT, $self->_get_platformfont );
	$self->StyleClearAll();
    $self->SetEOLMode( wxSTC_EOL_LF ); # unix style always
    
    $self->StyleSetForeground( wxSTC_DIFF_DEFAULT,          Wx::Colour->new( 127,   127,   127 ) );
    $self->StyleSetForeground( wxSTC_DIFF_COMMENT,          Wx::Colour->new( 0,   127,   0 ) );
    $self->StyleSetForeground( wxSTC_DIFF_COMMAND,          Wx::Colour->new(   0,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_DIFF_HEADER,            Wx::Colour->new( 40, 40,   40 ) );
    $self->StyleSetForeground( wxSTC_DIFF_POSITION,          Wx::Colour->new( 190,   130,   50 ) );
    $self->StyleSetForeground( wxSTC_DIFF_DELETED,           Wx::Colour->new( 192,   0, 0 ) );
    $self->StyleSetForeground( wxSTC_DIFF_ADDED,             Wx::Colour->new( 0,   0, 192 ) );
    
    $self->StyleSetItalic( wxSTC_DIFF_COMMENT, 1 );
    $self->StyleSetBold( wxSTC_DIFF_HEADER, 1 );
    
	$self->SetLexer(wxSTC_LEX_DIFF);
	$self->SetLayoutDirection(wxLayout_LeftToRight);
	
	$self->SetMarginLeft(0);
    $self->SetMarginRight(0);
    $self->SetMarginWidth(0, 0);
    $self->SetMarginWidth(1, 0);
    $self->SetMarginWidth(2, 5);
	
	$self->StyleSetBackground( wxSTC_STYLE_LINENUMBER,      Wx::Colour->new( 255,   255, 255 ) );
}

sub set_format_fixedwidth {
	my $self = shift;
	$self->SetShowLineNumbers(0);
    $self->StyleSetFont( wxSTC_STYLE_DEFAULT, $self->_get_platformfont );
	$self->StyleClearAll();
}



1;
