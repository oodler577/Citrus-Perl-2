#########################################################################################
# Package       CP::Application::Wx
# Description:  Wx specific 
# Created       Thu Dec 08 09:05:21 2011
# svn id        $Id: Wx.pm 13 2013-04-03 14:30:45Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Wx;

#########################################################################################

use CP::Perl;

use Wx qw( wxOK wxCENTRE wxCONFIG_USE_LOCAL_FILE wxID_OK
            wxUPDATE_UI_PROCESS_SPECIFIED :locale wxYES_NO
            wxYES :icon wxID_ANY wxTheApp wxLANGUAGE_USER_DEFINED
            :html wxWINDOW_VARIANT_SMALL wxUPDATE_UI_RECURSE
            :splashscreen wxWS_EX_TRANSIENT
            );

use Wx::Event qw( EVT_QUERY_END_SESSION EVT_END_SESSION
                  EVT_CLOSE EVT_HELP EVT_COMMAND );
use CP::Constant qw( :application );
use CP::Wx::BitmapCache;
use Wx::Help;
use Wx::Html;
use Wx::FS;
use CP;
use CP::Application::Base;
use CP::Language;
use CP::StandardPaths;
use CP::Wx::Event qw( :uiupdate );
use Wx::Locale;
use base qw( Wx::App CP::Wx::Common CP::Application::Base );
use CP::Wx::LogGui;

our $_uiupdatepending = 0;
our $_islegacywidgets = ( defined(&Wx::GraphicsContext::Create) ) ? 0 : 1;
our $_on_delayed_startup_event = Wx::NewEventType;

if( CP::IsMac()) {
    Wx::_MacSetFrontProcess() if CP::IsPackaged();  
} 

sub new {
    my $class = shift;
    my $self = $class->SUPER::new(@_);
    return $self;
}

sub is_legacy_widgets { $_islegacywidgets }

#--------------------------------------------------------
# Garbage - if we need to destroy an object inside an
# event handler and our platform / wxWidgets version
# does not like this, just CP::add_to_garbage($obj)
#--------------------------------------------------------

sub add_to_garbage {
    my( $self, $object) = @_;
    push @{ $self->{_cpwx_garbagestack} }, $object;
}

sub empty_garbage {
    my $self = shift;
    while(my $obj = shift @{ $self->{_cpwx_garbagestack} }) {
        CP::LogDebug('Garbaging %s', ref($obj));
        $obj->Destroy if $obj->can('Destroy');
    }
}

sub OnSingleInstanceRunning {
    my $self = shift;
    my $msg = t('You already have an instance of "%s" running.', $self->GetAppName);
    $msg .= "\n" . t('You may only run one instance of "%s" at a time.', $self->GetAppName);
    Wx::MessageBox( $msg, $self->GetAppName );
    return 0;
}

sub GetSplashInfo {
    my $self = shift;
    # override to return the bitmap params
    # in a derived app.
    # my $bitmapfile = '/usr/absolute/path/to/bitmapfile/bitmap.png';
    # my $bitmaptype = wxBITMAP_TYPE_PNG;
    # my $timeout    = 3000;
    my $bitmapfile = undef;
    my $bitmaptype = undef;
    my $timeout    = undef;
    return ( $bitmapfile, $bitmaptype, $timeout );
}

sub OnDelayedStartupEvent {
    my ( $self, $event ) = @_;
    # Override if you want to do something when the splash
    # screen closes or, if no splash, when app enters
    # MainLoop
}

sub OnSplash {
    my $self = shift;
    my( $bitmapfile, $bitmaptype, $timeout ) = $self->GetSplashInfo;
    
    my $dosplash = defined($bitmapfile);
    
    # connect the app to the OnDelayedStartupEvent that will
    # fire when the splash closes
    EVT_COMMAND($self, -1, $_on_delayed_startup_event, sub { shift->OnDelayedStartupEvent( @_ ); } );
    
    unless( $dosplash ) {
        # we are not showing a splash screen, but we must
        # raise the 'end splash' event for applications
        # that rely on it
        $self->{_cp_do_startupevent_in_new} = 1;
        return 1;
    }
        
    # first, see if we can get a valid bitmap
    my $bitmap = CP::LoadBitmap($bitmapfile, $bitmaptype);
    return 1 if !$bitmap;
    
    # create an event handler to push to SplashScreen
    my $evthandler = Wx::EvtHandler->new;
    EVT_CLOSE($evthandler, sub {
        my($handler, $event) = @_;
        Wx::Log::Resume();
        CP::LogDebug('Logging Resumed');
        if(my $topwin = wxTheApp->GetTopWindow()) {
            $topwin->Raise;
        }
        $event->Skip(1);
        my $newevent = Wx::CommandEvent->new($_on_delayed_startup_event, -1);
        $newevent->SetInt(1); # splash was shown
        $handler->AddPendingEvent( $newevent );
    });
    
    # We must suspend logging - if Wx enters an idle state
    # then any log messages will be flushed to a MODAL dialog.
    # This will kill startup in many situations.
    # Logging is resumed and any log messages flushed
    # when the SplashScreen closes.
    
    CP::LogDebug('Suspending Logging');
    Wx::Log::Suspend;
    $timeout ||= 3000;
    #my $splash = Wx::SplashScreen->new(
    #                       $bitmap,
    #                       wxSPLASH_CENTRE_ON_SCREEN|wxSPLASH_TIMEOUT,
    #                       $timeout, undef, -1 );
    
    my $splash = Wx::SplashScreen->new(
                           $bitmap,
                           wxSPLASH_TIMEOUT,
                           $timeout, undef, -1 );
    
    $splash->Centre;
    
    $splash->PushEventHandler($evthandler);
    $splash->SetName('Application Splash Window');
    return 1;
}

sub OnInit {
    my $self = shift;
    $self->{_cpwx_garbagestack} = [];
    #---------------------------------------------
    # Initialise Handlers
    #---------------------------------------------
    # handle all images
    Wx::InitAllImageHandlers();
    # we need a zip handler for our help controller
    Wx::FileSystem::AddHandler( Wx::ZipFSHandler->new() );    
    # Handle UI Updates manually
    Wx::UpdateUIEvent::SetMode( wxUPDATE_UI_PROCESS_SPECIFIED );
    Wx::UpdateUIEvent::SetUpdateInterval( -1 ); # manual updates
    
    #---------------------------------------------
    # Set Standard Wx Application Details
    #---------------------------------------------
        
    $self->SetAppName( CP::GetConfigValue('appname') );
    $self->SetVendorName( CP::GetConfigValue('vendorname') );
    {
        my $classname = join('-', (
                CP::GetConfigValue('vendorshortname'),
                CP::GetConfigValue('productname'),
                CP::GetConfigValue('appshortname') ));
        
        $self->SetClassName( $classname );
    }
    
    #---------------------------------------------
    # Load our Custom Log Class
    #---------------------------------------------
    CP::Wx::LogGui::SetLogControlClass('CP::Wx::LogGui::LogWindowGrid');
    CP::Wx::LogGui::EnableLogGui(1);
    
    #---------------------------------------------
    # Instance Check
    #---------------------------------------------
    
    if( CP::GetConfigValue('instance') == CP_INSTANCE_SINGLE) {
        # Single Instance Check
        $self->{_cp_wx_singleinstancecheck} = Wx::SingleInstanceChecker->new();
        $self->{_cp_wx_singleinstancecheck}->Create( CP::GetConfigValue('appguid') ); 
        if ($self->{_cp_wx_singleinstancecheck}->IsAnotherRunning()) {
            return 0 if !$self->OnSingleInstanceRunning;
        }
    }
    
    #---------------------------------------------
    # Do Splash
    #---------------------------------------------
    
    $self->OnSplash;# DO NOT PLACE THIS ANY EARLIER
    
    #---------------------------------------------
    # Locale
    #---------------------------------------------
    
    my $langconst = Wx::Locale::GetSystemLanguage; # system default
    CP::LogDebug(t('Default Language Constant is %s', $langconst));
    $langconst = $self->GetConfig->Read('/UserLocale', $langconst);
    CP::LogDebug(t('In Use Language Constant is %s',$langconst));
    #add our debugging language if debugging - just so it shows up
    # in selection dialog
    if(CP::GetDebug) {
        my $winlangsub = 0;
        my $debuglanguage = wxLANGUAGE_USER_DEFINED + 1;
        my $info = Wx::LanguageInfo->new($debuglanguage , 'ev_DB', $winlangsub, $winlangsub, 'CP Debugging Language' );
        Wx::Locale::AddLanguage( $info );
    }
    
    #---------------------------------------------
    # Bug in Right_to_Left for some locale
    # combinations so always expose some
    # workaround in your app. Probably
    # allow user to set locale to wxLANGUAGE_ENGLISH
    #---------------------------------------------
    
    $self->LoadLocale( $langconst );
    
    #---------------------------------------------
    # Help Setup
    #---------------------------------------------

    my $helpcontroller = Wx::HtmlHelpController->new( wxHF_DEFAULT_STYLE );
    $helpcontroller->UseConfig( $self->GetConfig() );
    $self->SetHelpController( $helpcontroller );
    {
        # Get The Index File
        my $localename = $self->GetCurrentLocale->GetCanonicalName(); # en_GB, en_US etc.
        # look for fullname first, then short name, hhp and htb, first under
        # current local and then in default en
        my $shortlocalename = $localename;
        $shortlocalename =~ s/_.+$//;
        my $helpfilename = CP::GetConfigValue('helpfile');

        my $respath = CP::GetResourcePath . '/help';
        my @checkfiles = (
            qq($respath/$localename/$helpfilename),
            qq($respath/$shortlocalename/$helpfilename),
            qq($respath/en/$helpfilename),
        );
        my $helpfilefound = 0;
        for my $file (@checkfiles) {
            if(-f $file) {
                $self->GetHelpController->AddBook($file, 0);
                $helpfilefound = 1;
                last;
            }
        }
    }
    
    #---------------------------------------------
    # Install Event Handlers
    #---------------------------------------------

    EVT_QUERY_END_SESSION( $self, sub { shift->OnQueryEndSession( @_ ); } );
    EVT_END_SESSION( $self, sub { shift->OnEndSession( @_ ); } );
    EVT_HELP($self, wxID_ANY, sub { $_[0]->OnEventContextHelp( $_[1] ); });
    EVT_CP_PROCESS_UIUPDATE( $self, wxID_ANY, sub { $_[0]->_zpwx_on_event_process_ui_update( $_[1] ); });
    
    #---------------------------------------------
    # Mac Handling
    #---------------------------------------------
    
    if( Wx::wxMAC() ) {
        Wx::MenuBar::MacSetCommonMenuBar( $self->mac_create_commonmenubar );
    }
    $self->SetExitOnFrameDelete(1);
    return 1;
}

#--------------------------------------
# UI Update Handling
#--------------------------------------

sub SendUIUpdate {
    my $self = shift;
    # stop recursive cascading if we contrive to cause it
    # elsewhere in the app
    $_uiupdatepending = 1;
    my $event = Wx::CommandEvent->new(cpEVT_ID_PROCESS_UIUPDATE, wxID_ANY);
    $self->AddPendingEvent($event);
}

sub _zpwx_on_event_process_ui_update {
    my( $self, $event) = @_; @_ = ();
    $_uiupdatepending = 0;
    $self->OnBeforeUIUpdate;
    $self->empty_garbage;
    if(my $topwin = $self->GetTopWindow) {
        $topwin->UpdateWindowUI( wxUPDATE_UI_RECURSE );
    }
}

sub OnBeforeUIUpdate { 1 }

sub OnExit {
    my $self = shift;
    $self->GetHelpController->Quit;
    $self->GetConfig->Flush();
}

sub MainLoop {
    my $self = shift;
    if($self->{_cp_do_startupevent_in_new}) {
        my $newevent = Wx::CommandEvent->new($_on_delayed_startup_event, -1);
        $newevent->SetInt(0); # splash was not shown
        $self->AddPendingEvent( $newevent );
    }
    $self->SUPER::MainLoop( @_ );
}

#---------------------------------------------------------------
# Custom Properties
#---------------------------------------------------------------
sub SetUserName { $_[0]->{_cp_app_username} = $_[1]; }
sub GetUserName { $_[0]->{_cp_app_username}; }
sub SetHelpController { $_[0]->{_cp_app_help_controller} = $_[1]; }
sub GetHelpController { $_[0]->{_cp_app_help_controller}; }
sub GetCurrentLocale { $_[0]->{_cp_app_currentlocale}; }
sub GetIconBundle { $_[0]->{_cp_app_iconbundle}; }
sub SetIconBundle { $_[0]->{_cp_app_iconbundle} = $_[1]; }

#---------------------------------------------------------------
# Custom Methods
#---------------------------------------------------------------

# call this to exit the application from code if you need to.
# On mac, will exit mainloop directly ( app may not close
# when last window exits on Mac )
sub ShutDown {
    my $self = shift;
    my $topwin = $self->GetTopWindow;
    if( $topwin->Close &&
        Wx::wxMAC() &&
        $self->IsMainLoopRunning )
    {
        $self->ExitMainLoop;
    }
}

sub GetValidTopWindow {
    my $self = shift;
    my $topwindow = wxTheApp->GetTopWindow;
    
    # Check we have a genuine top window
    unless(
        $topwindow &&
        $topwindow->can('AllowCPWxLogGuiParent') &&
        $topwindow->AllowCPWxLogGuiParent
          )
    {
        $topwindow = undef;
    }
    return $topwindow;
}

sub DisplayHelpTopic {
    my $self = shift;
    $self->GetHelpController->Display( @_ );
    $self->_setup_help_controller;
}

sub DisplayHelpTopicId {
    my $self = shift;
    $self->GetHelpController->DisplayId( @_ );
    $self->_setup_help_controller;
}

sub DisplayHelpContents {
    my $self = shift;
    $self->GetHelpController->DisplayContents;
    $self->_setup_help_controller;
}

sub _setup_help_controller {
    my $self = shift;
    return if !Wx::wxMAC();
    $self->mac_create_commonmenubar->MacInstallMenuBar;
    if(my $frame = Wx::Window::FindWindowByName('wxHtmlHelp')) {
        $frame->SetMenuBar($self->mac_create_commonmenubar);
    }
}

sub mac_create_commonmenubar {
    my $self = shift;
    require CP::Wx::MacCommonFileMenu;
    require CP::Wx::MacCommonHelpMenu;
    my $cmenubar = Wx::MenuBar->new();
    my $fmenuname = t('&File');
    my $hmenuname = 'Help'; # Help name string fixed for wxMAC
    $cmenubar->Append(CP::Wx::MacCommonFileMenu->new(undef)->CreateMenu, $fmenuname);
    $cmenubar->Append(CP::Wx::MacCommonHelpMenu->new(undef)->CreateMenu, $hmenuname);
    return $cmenubar;
}

sub OnMenuAbout {
    my $self = shift;
    my $info = Wx::AboutDialogInfo->new;
    
    my $tempstring = CP::GetConfigValue('appname');
    utf8::upgrade($tempstring);
    $info->SetName( $tempstring );
    
    $tempstring = CP::GetConfigValue('comments');
    utf8::upgrade($tempstring);
    $info->SetDescription( $tempstring );
    
    $tempstring = CP::GetConfigValue('copyright');
    utf8::upgrade($tempstring);
    $info->SetCopyright( $tempstring );
    $info->SetVersion( CP::GetConfigValue('version') );
    $info->SetWebSite( CP::GetConfigValue('supporturl') );
    $info->SetIcon( $self->GetIconBundle->GetIcon(128) );
    Wx::AboutBox( $info );
}

sub OnMenuPreferences {
    my $self = shift;
    CP::LogMessage(t('User Preferences Dialog Requested. Override OnMenuPreferences in derived application.'));
}

sub OnMenuExit {
    my $self = shift;
    $self->ShutDown;
}

sub GetConfig {
    my $self = shift;
    if(!defined($self->{_cp_app_config}) ) {
        my $localfilename = $self->GetConfigFilePath;
        CP::LogDebug('Using Wx config file %s', $localfilename);
        $self->{_cp_app_config} = Wx::FileConfig->new( $self->GetAppName() , $self->GetVendorName() ,$localfilename, '', wxCONFIG_USE_LOCAL_FILE );
    }
    return $self->{_cp_app_config};
}

sub GetConfigFilePath {
    my $self = shift;
    my $spath = CP::StandardPaths->new;
    return $spath->GetAppConfigDirectory . '/wxapp.config';
}

sub LoadLocale {
    my( $self, $langid) = @_;
    $self->{_cp_app_currentlocale} = undef;

    my $locale = Wx::Locale->new($langid);

    # add lookup prefixes
    my $appprefix = CP::GetResourcePath() . '/lang';
    $locale->AddCatalogLookupPathPrefix( $appprefix );

    # add catalogs in order
    my($shortfile, $longfile);

    my $langname = $locale->GetCanonicalName(); # en_GB, en_US etc.

    my $shortname = ( $langname ) ? substr($langname,0,2) : 'en';

    my $filename = qq($appprefix/$shortname.mo);
    $shortfile = 1 if -f $filename;

    if($shortfile) {
        my $result = $locale->AddCatalog( $shortname ) ;
        CP::LogWarning( t('Unable to load language for locale') . ' %s', $shortname) if !$result;
    }

    $filename = qq($appprefix/$langname.mo);

    $longfile = 1 if -f $filename;
    if( ($longfile) && ( $shortname ne $langname) ) {
        my $result = $locale->AddCatalog( $langname );
        CP::LogWarning( t('Unable to load language for locale') . ' %s', $langname) if !$result;
    }
    $self->{_cp_app_currentlocale} = $locale;
}

sub GetLocaleFromUser {
    my $self = shift;
    my $topwindow = $self->GetTopWindow;

    # set this every call so that get text can work
    my %langdialogstrings = (
        title   => t('Application User Language'),
        msg     => t('Select the required language for this application.'),
        choices => [
                     t('English'),
                     t('English (UK)'),

                    ],
        data    => [ 
                     wxLANGUAGE_ENGLISH,
                     wxLANGUAGE_ENGLISH_UK,
                    ],
    );

    if(CP::GetDebug) {
        push(@{ $langdialogstrings{choices} }, t('CP Debugging Language') );
        push(@{ $langdialogstrings{data} }, wxLANGUAGE_USER_DEFINED + 1 );
    }

    my $langid = Wx::GetSingleChoiceData(
        $langdialogstrings{msg},
        $langdialogstrings{title},
        $langdialogstrings{choices},
        $langdialogstrings{data},
        $topwindow);

    if($langid) {
        $self->LoadLocale( $langid );
        $self->GetConfig->Write('/UserLocale', $langid);
        $topwindow->UpdateWindowUI() if $topwindow;
    }
}

#---------------------------------------------
# Event Handlers
#---------------------------------------------

sub OnQueryEndSession {
    my ($self, $event) = @_;
    $event->Skip(1);
}

sub OnEndSession {
    my ($self, $event) = @_;
    $event->Skip(1);
    $self->ShutDown;
}

sub OnEventContextHelp {
    my ($self, $event) = @_;
    $event->Skip(1);
    my $class = ref($self);
    CP::LogDebug('Context Help Called For: %s', $class);
    $self->DisplayHelpContents();
}

#--------------------------------------

no warnings;
no strict;

package Wx::HtmlHelpFrame;  @ISA = qw( Wx::Frame );

1;
