#########################################################################################
# Package       CP::Wx::Common
# Description:  Common Wx Object Methods 
# Created       Wed Feb 24 02:25:23 2010
# svn id        $Id: Common.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2010 Mark Dootson
#########################################################################################

package CP::Wx::Common;
use CP::Perl;
use Wx qw( wxOK wxICON_ERROR wxOK wxICON_INFORMATION wxYES_NO wxICON_QUESTION wxYES
           wxICON_EXCLAMATION wxICON_WARNING wxICON_HAND
           wxDD_DEFAULT_STYLE wxDD_DIR_MUST_EXIST wxFD_OPEN wxFD_FILE_MUST_EXIST wxID_CANCEL
           wxFD_MULTIPLE wxFD_OVERWRITE_PROMPT wxFD_SAVE wxTheApp wxCENTRE);

use CP::Language;

require Exporter;
use base qw( Exporter );

sub _get_parent_for_dialog {
    my $self = shift;
    my $parent;
    if( $self->isa('Wx::App') ) {
        $parent = undef;
    } elsif( $self->isa('Wx::Dialog') || $self->isa('Wx::Frame') ) {
        $parent = $self;
    } else {
        $parent = $self->GetTopLevelParent or undef;
    }
    return $parent;
}

sub WaitForError {
    my ($self, $msg, $title) = @_;
    $title ||= wxTheApp->GetAppName();
    Wx::MessageBox($msg, $title, wxOK|wxICON_ERROR, $self->_get_parent_for_dialog);
}

sub WaitForExclamation {
    my ($self, $msg, $title) = @_;
    $title ||= wxTheApp->GetAppName();
    Wx::MessageBox($msg, $title, wxOK|wxICON_EXCLAMATION, $self->_get_parent_for_dialog);
}

sub MessageBox { shift->WaitForMessage( @_ ); }

sub WaitForMessage {
    my ($self, $msg, $title) = @_;
    $title ||= wxTheApp->GetAppName();
    Wx::MessageBox($msg, $title, wxOK|wxICON_INFORMATION, $self->_get_parent_for_dialog);
}

sub WaitForWarning {
    my ($self, $msg, $title) = @_;
    $title ||= wxTheApp->GetAppName();
    Wx::MessageBox($msg, $title, wxOK|wxICON_WARNING, $self->_get_parent_for_dialog);
}

sub WaitForQuestion {
    my ($self, $msg, $title) = @_;
    $title ||= wxTheApp->GetAppName();
    my $rval;
    if(Wx::MessageBox($msg, $title, wxYES_NO|wxICON_QUESTION, $self->_get_parent_for_dialog ) == wxYES) {
        return 1;
    } else {
        return 0;
    }
    return $rval;
}

sub WaitForString {
    my($self, $message, $default, $caption) = @_;
    my $returnstring = undef;
    $default = (defined($default)) ? $default : '';
    $caption = (defined($caption)) ? $caption : wxTheApp->GetAppName();
    my $parent = $self->_get_parent_for_dialog;
    
    my $dialog = Wx::TextEntryDialog->new
        ( $parent,
          $message,
          $caption,
          $default,
        );

    if( $dialog->ShowModal != wxID_CANCEL ) {
        $returnstring = $dialog->GetValue;
    }
    
    $dialog->Destroy;
    return $returnstring;
}

sub WaitForPassword {
    my($self, $message, $default, $caption) = @_;
    my $returnstring = undef;
    $default = (defined($default)) ? $default : '';
    $caption = (defined($caption)) ? $caption : wxTheApp->GetAppName();
    my $parent = $self->_get_parent_for_dialog;
    
    my $dialog = Wx::PasswordEntryDialog->new
        ( $parent,
          $message,
          $caption,
          $default,
        );

    if( $dialog->ShowModal != wxID_CANCEL ) {
        $returnstring = $dialog->GetValue;
    }
    
    $dialog->Destroy;
    return $returnstring;
}

sub DirectoryDialog {
    my $self = shift;
    my %parms = @_;

    $parms{prompt} ||= t('Select a Directory or Folder');
    $parms{context} ||= 'default';
    $parms{mustexist} ||= 0;
    
    my $defaultpath = $parms{defaultpath} || '';

    my $style = $parms{mustexist} ? (wxDD_DEFAULT_STYLE|wxDD_DIR_MUST_EXIST) : wxDD_DEFAULT_STYLE;

    my $contextpath = wxTheApp->GetConfig->Read('/dialogcontextpath/' . $parms{context});
    $contextpath = ($contextpath && (-d $contextpath) ) ? CP::GetPerlPath($contextpath) : '';
    
    my $usepath = $defaultpath || $contextpath;
    
    my $dialog = Wx::DirDialog->new( $self->_get_parent_for_dialog , $parms{prompt}, $contextpath, $style );
    $dialog->Centre;
    my $result = $dialog->ShowModal();
    my $path = CP::GetPerlPath($dialog->GetPath());
    $dialog->Destroy;
    return undef if($result == wxID_CANCEL);
    wxTheApp->GetConfig->Write('/dialogcontextpath/' . $parms{context}, $path);
    return $path;
}

sub OpenFileDialog { shift->OpenSingleFileDialog(@_); }

sub OpenSingleFileDialog {
    my $self = shift;
    my %parms = @_;

    $parms{prompt} ||= t('Select a File to Open');
    $parms{context} ||= 'default';
    $parms{filename} ||= '';
    $parms{mustexist} ||= 0;
    $parms{filters} ||= [ {text => 'All Files', mask => '*'} ];
    $parms{defaultpath} ||= '';

    my $style = $parms{mustexist} ? (wxFD_OPEN|wxFD_FILE_MUST_EXIST) : wxFD_OPEN;
    $self->_common_single_file_dialog(%parms, style => $style);
}

sub SaveFileDialog {
    my $self = shift;
    my %parms = @_;

    $parms{prompt} ||= t('Save File');
    $parms{context} ||= 'default';
    $parms{filename} ||= '';
    $parms{mustexist} ||= 0;
    $parms{filters} ||= [ {text => 'All Files', mask => '*.*'} ];
    $parms{defaultpath} ||= '';

    if(!defined($parms{overwriteprompt})) { $parms{overwriteprompt} = 1; }

    my $style = $parms{overwriteprompt} ? (wxFD_OVERWRITE_PROMPT|wxFD_SAVE) : wxFD_SAVE;

    $self->_common_single_file_dialog(%parms, style => $style);
}

sub _common_single_file_dialog {
    my $self = shift;
    my %parms = @_;

    my $contextpath = wxTheApp->GetConfig->Read('/dialogcontextpath/' . $parms{context}, '');
    $contextpath = ($contextpath && (-d $contextpath) ) ? CP::GetPerlPath($contextpath) : '';
    $parms{defaultpath} ||= $contextpath;

    my @filemasks = ();
    for my $filter (@{ $parms{filters} }) {
        push(@filemasks, qq($filter->{text} ($filter->{mask})|$filter->{mask}) );
    }
    my $filemask = join('|', @filemasks);

    my $dialog = Wx::FileDialog->new
        (
            $self->_get_parent_for_dialog,
            $parms{prompt},
            $parms{defaultpath},
            $parms{filename},
            $filemask,
            $parms{style}
        );
        
    my $filepath = '';
    my $newcontextdir = '';

    if( $dialog->ShowModal == wxID_CANCEL ) {
        $filepath = '';
    } else {
        $filepath = CP::GetPerlPath( $dialog->GetPath );
        $newcontextdir = $filepath;
        $newcontextdir =~ s/\/[^\/]+$//;
    }
    
    $dialog->Destroy;
    return undef if(!$filepath);

    # save the context
    wxTheApp->GetConfig->Write('/dialogcontextpath/' . $parms{context}, $newcontextdir) if -e $newcontextdir;

    return $filepath;    
}

sub OpenMultipleFileDialog {
    my $self = shift;
    my %parms = @_;

    $parms{prompt} ||= t('Select a File or Files');
    $parms{context} ||= 'default';
    $parms{filters} ||= [ {text => 'All Files', mask => '*.*'} ];
    $parms{defaultpath} ||= '';

    my $style = wxFD_OPEN|wxFD_FILE_MUST_EXIST|wxFD_MULTIPLE ;

    my $contextpath = wxTheApp->GetConfig->Read('/dialogcontextpath/' . $parms{context}, '');
    $contextpath = ($contextpath && (-d $contextpath) ) ? CP::GetPerlPath($contextpath) : '';
    $parms{defaultpath} ||= $contextpath;

    my @filemasks = ();
    for my $filter (@{ $parms{filters} }) {
        push(@filemasks, qq($filter->{text} ($filter->{mask})|$filter->{mask}) );
    }
    my $filemask = join('|', @filemasks);

    my $dialog = Wx::FileDialog->new
        (
            $self->_get_parent_for_dialog,
            $parms{prompt},
            $parms{defaultpath},
            '',
            $filemask,
            $style
        );
    $dialog->Centre;
    
    my @filepaths = ();
    my $newcontextdir = '';

    if( $dialog->ShowModal != wxID_CANCEL ) {
        @filepaths = $dialog->GetPaths();
    }
    
    $dialog->Destroy;
    my @perlpaths = ();

    for(@filepaths){
        push(@perlpaths, CP::GetPerlPath($_) );
    }

    if( @perlpaths ) {
        $newcontextdir = $perlpaths[0];
        $newcontextdir =~ s/\/[^\/]+$//;
        wxTheApp->GetConfig->Write('/dialogcontextpath/' . $parms{context}, $newcontextdir);
    }

    return (@perlpaths);
}

1;
