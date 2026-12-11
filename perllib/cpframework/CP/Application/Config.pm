#########################################################################################
# Package       CP::Application::Config
# Description:  Application Configuration
# Created       Thu Dec 08 09:13:19 2011
# svn id        $Id: Config.pm 9 2013-04-02 15:50:28Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Application::Config;

#########################################################################################

############################################################

package CP;

############################################################
use CP::Perl;
use Storable;
use File::Spec;
use CP::Constant qw( :log :application :wxversion );
use CP::Language;
use File::Path qw( remove_tree );
use Time::Local;
use Try::Tiny;

our %_LOGTARGETS;
our $_LOGLEVEL = 3; #default
our $_DEBUG;
our $_VERBOSE = 0;
our @_serial_array = ( 0 );
our $_max_serial = 2147483646;
our %_inclibs = ();
our $_ISPACKAGED = 0;
our $_ISCONFIGURED;
our $_GUIDGEN;
our $_HOSTNAME;
our $_CONFIG;
our $_ISWXAPP;
our $_CPLOADED;
our $_WINAPI;
our $_WXVERSION;
our $_WINAPICONFIGURED = 0;

#--------------------------------------------------
# General helper constants
#--------------------------------------------------

use constant ISWINDOWS  => CP::Constant::CP_WINDOWS;
use constant ISMSYS     => CP::Constant::CP_MSYS;
use constant ISMACOSX   => CP::Constant::CP_MAC;
use constant ISLINUX    => CP::Constant::CP_UNIX;
use constant ISMSW      => ISWINDOWS;
use constant ISMAC      => ISMACOSX;
use constant ISGTK      => ISLINUX;

#--------------------------------------------------
# General helpers
#--------------------------------------------------

sub IsMainThread { ( $threads::threads && threads->tid != 0 ) ? 0 : 1; }
sub IsChildThread{ !IsMainThread() }
sub IsWindows    { ISWINDOWS }
sub IsMSYS       { ISMSYS }
sub IsMac        { ISMACOSX }
sub IsLinux      { ISLINUX }
sub IsPackaged   { $_ISPACKAGED }
sub TheApp       { ( $_ISWXAPP ) ? Wx::wxTheApp() : $CP::Application::Console::CONSOLEAPP;}
sub GetUserName  { return (CP::IsWindows()) ? getlogin : (getpwuid($<))[0]; }
sub IsWxApp      { $_ISWXAPP }

sub GetNewGUID {
    if( !$_GUIDGEN ) { require Data::UUID; import Data::UUID; $_GUIDGEN = Data::UUID->new(); }
    $_GUIDGEN->create_str();
}

#----------------------------------------------------
# Logging
#----------------------------------------------------

sub LogError   { $_->Log( CP_LOG_LEVEL_ERROR,   @_ ) for ( EnumLogTargets() ); }
sub LogWarning { $_->Log( CP_LOG_LEVEL_WARN,    @_ ) for ( EnumLogTargets() ); }
sub LogMessage { $_->Log( CP_LOG_LEVEL_MESSAGE, @_ ) for ( EnumLogTargets() ); }
sub LogNotice  { $_->Log( CP_LOG_LEVEL_NOTICE,  @_ ) for ( EnumLogTargets() ); }
sub LogInfo    { $_->Log( CP_LOG_LEVEL_INFO,    @_ ) for ( EnumLogTargets() ); }
sub LogDebug   { $_->Log( CP_LOG_LEVEL_DEBUG,   @_ ) for ( EnumLogTargets() ); }
sub LogVerbose { if( $_VERBOSE ) { $_->Log( CP_LOG_LEVEL_DEBUG,   @_ ) for ( EnumLogTargets() ); } }
sub LogStatus  { $_->LogStatus( @_ )                 for ( EnumLogTargets() ); }
sub LogFlush   { $_->LogFlush()                      for ( EnumLogTargets() ); }
sub LogAnyLevel{ $_->Log( @_ )                       for ( EnumLogTargets() ); }

sub LogFormatErrors {
    my ($errors, $message) = @_;
    my @lines = split(/\n/, $errors);
    for my $line ( @lines ) {
        $line =~ s/ at .+ line \d+.*$// if(!$_DEBUG);
        CP::LogError($line);
    }
    CP::LogError($message);
}

sub EnumLogTargets {
    my @targets = ();
    while( my($id, $target) = each( %_LOGTARGETS  ) ) {
        push(@targets, $target) if defined($target);
    }
    return @targets;
}

sub GetEffectiveLogLevel { return ( $_DEBUG ) ? CP_LOG_LEVEL_DEBUG : $_LOGLEVEL; }

sub AddLogTarget {
    my $logtarget = shift;
    my $serial = _get_serial();
    $_LOGTARGETS{$serial} = $logtarget;
    $logtarget->SetSerial($serial);
    CP::LogDebug(t('Installed Log Target: %s : with serial : %s', $logtarget->GetType, $logtarget->GetSerial));
}

sub SetConsoleLogIfNeeded {
    # reason to auto add console
    # we are a Wx app but the log level is 4+ or debug is set
    # we are a Console APP
    my $apptype =  CP::GetConfigValue('apptype');
    my $removeneeded = ( !$_DEBUG
                         && $apptype == CP_APP_WX
                         && $_LOGLEVEL < CP_LOG_LEVEL_INFO
                        );
    my $addneeded    = ( $_DEBUG
                         || $apptype == CP_APP_CONSOLE
                         || $_LOGLEVEL >= CP_LOG_LEVEL_INFO
                        );
    
    my $logserial    = 0;
    
    foreach my $log ( EnumLogTargets() ) {
        if( $log->isa('CP::LogTarget::Console') ) {
            $logserial = $log->GetSerial;
            last;
        }
    }
    
    if( $logserial && $removeneeded ) {
        RemoveLogTarget( $logserial );
    } elsif( $addneeded && !$logserial ) {
        require CP::LogTarget::Console;
        AddLogTarget(CP::LogTarget::Console->new());
    }
}

sub RemoveLogTarget {
    my $logtarget = shift;
    croak('Undefined LogTarget') if !$logtarget;
    my $targetid = (ref($logtarget)) ? $logtarget->GetSerial : $logtarget;
    if($targetid && exists($_LOGTARGETS{$targetid})) {
        my $deletedtarget = $_LOGTARGETS{$targetid};
        delete($_LOGTARGETS{$targetid});
        CP::SetConsoleLogIfNeeded;
        CP::LogDebug(t('Removing Log Target: %s : with serial : %s', $deletedtarget->GetType, $deletedtarget->GetSerial));
    } else {
        CP::LogDebug(t('Log Target Serial %s is not a current log target', $logtarget->GetSerial) );
    }
}

sub GetSerial { CP::_get_serial(); }

sub _get_serial {
    my $id = (scalar @_serial_array) -1;
    $_serial_array[$id] ++;
    if($_serial_array[$id] >= $_max_serial) {
        $id ++;
        push(@_serial_array, 0);
    }
    my $tid = ( $threads::threads ) ? threads->tid : 0;
    return join('-', ('T', $tid, @_serial_array ));
}

sub SetLogLevel {
    my $newlevel = shift;
    $newlevel = 3 if($newlevel == 2); # levels message / notice are really equivalent
    $_LOGLEVEL = $newlevel;
    CP::SetConsoleLogIfNeeded;
}

sub SetDebug {
    $_DEBUG = shift;
    CP::SetConsoleLogIfNeeded;
    CP::LogDebug(t('Setting Debug: %s', ( $_DEBUG ) ? 'ON' : 'OFF'));
}

sub SetVerbose {
    $_VERBOSE = shift;
    $Carp::Verbose = $_VERBOSE;
    CP::SetConsoleLogIfNeeded;
    CP::LogDebug(t('Setting Carp Verbose: %s', ($_VERBOSE) ? 'ON' : 'OFF'));
    return if !CP::IsWxApp();
    return if !defined(&Wx::Log::GetActiveTarget);
    if( my $log = Wx::Log::GetActiveTarget() ) {
        CP::LogDebug(t('Setting wxWidgets Verbose: %s', ($_VERBOSE) ? 'ON' : 'OFF'));
        $log->SetVerbose($_VERBOSE);
    }
}

sub GetDebug { $_DEBUG; }

sub GetVerbose { $_VERBOSE; }

#--------------------------------------------------
# Hand rolled path transforms - because we like
# them and are reluctant to let go even though
# we realise there have been better alternatives
# available for a decade.
#--------------------------------------------------

sub GetPerlPath {
    my ($initpath) = @_;
    # return for none MSW
    my $path = File::Spec->rel2abs($initpath);
    return $path if( CP::IsMSYS || !CP::IsWindows() );
    
    $path =~ s/^\s+//;
    $path =~ s/\s+$//;
    return $path if $path eq '';
    $path =~ s/\\/\//g;
    $path =~ s/^\/\//\\\\/; # unc paths
    
    if(!-e $path) {
        my $fullpath = $path;
        $fullpath =~ s/\\/\//g;
        $fullpath =~ s/^\/\//\\\\/; # unc paths
        my @pathbits = split(/\//, $path);
        my $newpath = shift(@pathbits); # volume for doze
        while(my $checkpart = shift(@pathbits) ){
            $newpath .= '/' . $checkpart;
            if(-e $newpath) {
                $newpath = CP::GetPerlPath($newpath);
            }
        }
        
        return $newpath;
    }

    my $shortpathstr = Win32::GetShortPathName($path);
    my $longpathstr = Win32::GetLongPathName($path);

    my @shortnames = split(/\//, $shortpathstr);
    my @longnames = split(/\//, $longpathstr);

    my $limit = (scalar @shortnames);
    my $index = 0;
    my @outpath = ();

    while($index < $limit) {
        if($longnames[$index] =~ /\s/) {
            push(@outpath, $shortnames[$index]);
        } else {
            push(@outpath, $longnames[$index]);
        }
        $index ++;
    }
    my $newpath = join('/', @outpath);
    return $newpath;
}

sub GetSystemPath {
    my ($initpath) = @_;
    my $path = File::Spec->rel2abs($initpath);

    # return for none MSW
    return $path if( CP::IsMSYS || !CP::IsWindows() );

    if(!-e $path) {
        my $fullpath = $path;
        $fullpath =~ s/\\/\//g;
        $fullpath =~ s/^\/\//\\\\/; # unc paths
        my @pathbits = split(/\//, $path);
        my $newpath = shift(@pathbits); # volume for doze
        while(my $checkpart = shift(@pathbits) ){
            $newpath .= "\\" . $checkpart;
            if(-e $newpath) {
                $newpath = CP::GetSystemPath($newpath);
            }
        }
        $newpath =~ s/\//\\/g;
        return $newpath;
    }

    $path =~ s/\//\\/g;
    return Win32::GetLongPathName($path);
}

sub PathIsAbsolute { ( (!CP::IsWindows && ($_[0] =~ /^[\/\\]/)) || (CP::IsWindows && ($_[0] =~ /^[A-Za-z]:/) ) ); }

sub GetFullSystemPath {
    my ($path) = @_;
    my $fullpath = File::Spec->rel2abs($path);
    return CP::GetSystemPath($fullpath);
}

sub GetFullPerlPath {
    my ($path) = @_;
    my $fullpath = CP::GetFullPath($path);
    return CP::GetPerlPath($fullpath);
}

sub GetFullPath { File::Spec->rel2abs($_[0]) };

sub PurgeDirectory {
    my($directory, $keeproot) = @_;
    $keeproot ||=0;
    my $errors;
    my $result;
    remove_tree($directory, { verbose => 0, error => \$errors, keep_root => $keeproot, result => \$result } );
    return ($errors, $result);
}


sub GetPathInInc {
    my $searchpath = shift;
    my $returnpath;
    for my $inc ( @INC ) {
        if( -e qq($inc/$searchpath) ) {
            $returnpath = qq($inc/$searchpath);
            last;
        }
    }
    return $returnpath;
}

sub SlurpDirectory {
    my ($directory, $coderef, $recurseflag, $dirlisting) = @_;
    my $callback = ( ref($coderef) eq 'CODE' ) ? $coderef : sub ($$) { 1 };
    my $recurse = (defined($recurseflag)) ? $recurseflag : 1;
    $dirlisting = (defined($dirlisting)) ? $dirlisting : 0;
    my @files = ();
    my @tempfiles = ();
    eval {
        opendir(MYDIR, $directory) or croak( qq(Error opening directory: $!) );
        @tempfiles = grep { $_ ne '.' && $_ ne '..' && &$callback($_, $directory) } readdir(MYDIR);
        closedir(MYDIR);
    };
    if($@) {
        CP::LogWarning(t('Unable to open directory %s', $directory) );
    }
    #croak($@) if($@);
    for my $filename (@tempfiles)
    {
        my $filepath = qq($directory/$filename);
        
        $filepath = CP::GetPerlPath( $filepath );
        
        if ( -d $filepath) {
            push( @files, $filename ) if $dirlisting;
            next if !$recurse;
            next if ! -R $filepath;
            my @dirfiles = CP::SlurpDirectory($filepath, $callback, $recurse, $dirlisting);
            for my $dfile (@dirfiles) {
                push(@files, qq($filename/$dfile));
            }
        } else {
            push( @files, $filename ) if !$dirlisting;
        }
    }
    
    return @files;
}

#--------------------------------------------------------------------------------
# Config & Option accessors
#--------------------------------------------------------------------------------

sub GetCommandOption { CP::Application::Options::GetCommandOption( @_ ) }
sub SetCommandOption { CP::Application::Options::SetCommandOption( @_ ) }

sub GetConfigValue {
    my $configname = shift;
    if( exists( $_CONFIG->{$configname} ) ) {
        return $_CONFIG->{$configname};
    } else {
        CP::LogError(t('Invalid configuration setting %s', $configname));
    }
}

sub SetConfigValue {
    my ( $configname, $configvalue) = @_;
    if( exists( $_CONFIG->{$configname} ) ) {
        return $_CONFIG->{$configname} = $configvalue;
    } else {
        CP::LogError(t('Invalid configuration setting %s', $configname));
    }
}

#----------------------------------------------------
# RunApp
#----------------------------------------------------

sub RunApp {
    require CP;
    
    my $apptype  = CP::GetConfigValue('apptype');
    my $appclass = CP::GetConfigValue('appclass');
    
    # do Wx specific stuff
    if( $apptype ==  CP_APP_WX  ) {
        require CP::LogTarget::Wx;
        CP::AddLogTarget( CP::LogTarget::Wx->new() );
    }
    
    $appclass->require or croak $@;
    my $app = $appclass->new();
    
    CP::_setup_windows_console() if CP::IsWindows && CP::GetConfigValue('configurewinconsole');
    
    # flush any optionerrors and reapply
    # deffered SetVerbose from option handling
    CP::SetVerbose(CP::GetVerbose());
    my @opterrors = CP::Application::Options::GetOptionErrors();
    for( @opterrors ) {
        chomp;
        CP::LogWarning($_);
    }
    CP::LogWarning(t('There were warnings encountered while processing command line options')) if @opterrors;
    
    $app->OnInit if $apptype != CP_APP_WX;
    $app->MainLoop;
    $app->OnExit if $apptype != CP_APP_WX;
}

#--------------------------------------------------
# Subs from support modules
#--------------------------------------------------

sub GetProjectRoot     { CP::Application::Packager::get_project_root(); }
sub GetProjectBin      { CP::Application::Packager::get_project_bin(); }
sub GetResourcePath    { CP::Application::Packager::get_resource_path(); }
sub GetResourceFile    { CP::Application::Packager::get_resource_file($_[0]); }
sub GetResourceContent { CP::Application::Packager::get_resource_content($_[0]); }
sub GetAppBin          { CP::Application::Packager::get_app_bin(); }

sub GetBitmapResource  {
    return undef if !CP::IsWxApp();
    my ( $respath, $bitmaptype, $nocache ) = @_;
    my $filepath = RF($respath);
    CP::Wx::BitmapCache::LoadBitmap( $filepath, $bitmaptype, $nocache );
}

#--------------------------------------------------------------------------------
# Utilities
#--------------------------------------------------------------------------------

sub GetWxMajorVersion {
    return $_WXVERSION if defined($_WXVERSION );
    return CP_WX_VERSION_NONE if !defined(&Wx::wxVERSION);
    if( Wx::wxVERSION() < 0.2009 ) {
        $_WXVERSION = CP_WX_VERSION_28;
    } elsif( Wx::wxVERSION() < 0.3 ) {
        $_WXVERSION = CP_WX_VERSION_29;
    } else {
        $_WXVERSION = CP_WX_VERSION_30;
    }
    return $_WXVERSION;
}

sub LoadBitmap {
    my($filename, $filetype) = @_;
    # we want to ignore warnings
    # about format inconsistencies
    # if valid bitmap is returned
    Wx::Log::EnableLogging(0);
    my $catcherrors;
    my $bitmap;
    try {
        $bitmap = Wx::Bitmap->new($filename, $filetype);
    } catch {
        $catcherrors = $_;
    };
    
    Wx::Log::EnableLogging(1);
    if( $catcherrors ) {
        CP::LogError(t('Failed to load bitmap %s : %s', $filename, $catcherrors));
        return undef;
    } else {
        return $bitmap;
    }
}


sub CompareValues {
    my($firstval, $secondval) = @_;
    my $rval = 0;
    if(!ref($firstval) && !ref($secondval)) {
        $rval = ( $firstval eq $secondval ) ? 1 : 0;
    } elsif(ref($firstval) eq ref($secondval)) {
        $Storable::canonical = 1;
        my $checkone = Storable::freeze($firstval);
        my $checktwo = Storable::freeze($secondval);
        $Storable::canonical = 0;
        $rval = ( $checkone eq $checktwo) ? 1 : 0;
    } else {
        $rval = 0
    }
    return $rval;
}

sub GetHostName {
    return $_HOSTNAME if defined $_HOSTNAME;
    $_HOSTNAME = ghname() if defined &ghname;
    return $_HOSTNAME if defined $_HOSTNAME;
    if(CP::IsWindows) {
        $_HOSTNAME = Win32::DomainName() . qq(\\) . Win32::NodeName();
    } else {  # fallover - from Sys::Hostname without importing
        # all of its dependencies
        
        local $ENV{PATH} = '/usr/bin:/bin:/usr/sbin:/sbin';
    
        # method 2 - syscall is preferred since it avoids tainting problems
        # XXX: is it such a good idea to return hostname untainted?
        eval {
        local $SIG{__DIE__};
        require "syscall.ph";
        $_HOSTNAME = "\0" x 65; ## preload scalar
        syscall(&SYS_gethostname, $_HOSTNAME, 65) == 0;
        }
    
        # method 2a - syscall using systeminfo instead of gethostname
        #           -- needed on systems like Solaris
        || eval {
        local $SIG{__DIE__};
        require "sys/syscall.ph";
        require "sys/systeminfo.ph";
        $_HOSTNAME = "\0" x 65; ## preload scalar
        syscall(&SYS_systeminfo, &SI_HOSTNAME, $_HOSTNAME, 65) != -1;
        }
    
        # method 3 - trusty old hostname command
        || eval {
        local $SIG{__DIE__};
        local $SIG{CHLD};
        $_HOSTNAME = `(hostname) 2>/dev/null`; # bsdish
        }
    
        # method 4 - use POSIX::uname(), which strictly can't be expected to be
        # correct
        || eval {
        local $SIG{__DIE__};
        require POSIX;
        $_HOSTNAME = (POSIX::uname())[1];
        }
    
        # method 5 - sysV uname command (may truncate)
        || eval {
        local $SIG{__DIE__};
        $_HOSTNAME = `uname -n 2>/dev/null`; ## sysVish
        }
    
        # method 6 - Apollo pre-SR10
        || eval {
        local $SIG{__DIE__};
            my($a,$b,$c,$d);
        ($_HOSTNAME,$a,$b,$c,$d)=split(/[:\. ]/,`/com/host`,6);
        }
        
        || CP::LogWarning('HOSTNAME NOT FOUND');
    }
    return $_HOSTNAME if defined $_HOSTNAME;
    $_HOSTNAME = 'UNKNOWNHOST';
    return $_HOSTNAME;
}

sub ShowWindowsConsole {
    my $show = shift;
    return if !CP::IsWindows;
    CP::_configure_winapi() if !$_WINAPICONFIGURED;
    my $console = $_WINAPI->{GetConsoleWindow}->Call();
    $_WINAPI->{ShowWindow}->Call($console, $show);
}

sub _configure_winapi {
    require Win32::API;
    $_WINAPI->{GetConsoleWindow} = Win32::API->new('kernel32.dll', 'GetConsoleWindow', '', 'N');
    $_WINAPI->{ShowWindow}       = Win32::API->new('user32.dll',   'ShowWindow', 'NI', 'N');
    $_WINAPICONFIGURED = 1;
}

sub _setup_windows_console {
    require Win32::Console;
    my $title = Win32::Console::Title();
    my $isdebugconsole = ($title =~ /^\{[A-F0-9]{8}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{4}-[A-F0-9]{12}\}$/i ) ? 1 : 0;
    if( $isdebugconsole ) {
        Win32::Console::Title( CP::GetConfigValue('appname') . qq( GUI Mode Console PID $$) );
        ShowWindowsConsole(1) if $_DEBUG;
    }
}

#-------------------------------------------------------
# TIMESTAMP utilities
# ALL utilities assume UTC - because that's what we need
#-------------------------------------------------------

sub GetTimeStampDeltaSeconds {
    my($timestamp, $deltaseconds) = @_;
    my $epoch = CP::TimeStampToEpoch($timestamp);
    $epoch += $deltaseconds;
    my $newstamp = CP::EpochToTimeStamp($epoch);
    return $newstamp;
}

sub GetTimeStampDeltaMinutes {
    my($timestamp, $delta) = @_;
    my $seconds = $delta * 60;
    return CP::GetTimeStampDeltaSeconds($timestamp, $seconds);
}

sub GetTimeStampDeltaHours {
    my($timestamp, $delta) = @_;
    my $seconds = $delta * 60 * 60;
    return CP::GetTimeStampDeltaSeconds($timestamp, $seconds);
}

sub GetTimeStampDeltaDays {
    my($timestamp, $delta) = @_;
    my $seconds = $delta * 60 * 60 * 24;
    return CP::GetTimeStampDeltaSeconds($timestamp, $seconds);
}

sub TimeStampToEpoch {
    my $timestamp = shift;
    my($datepart, $longtimepart) = split(/ /, $timestamp);
    my($timepart, $fractional) = split(/\./, $longtimepart);
    my($year,$mon,$day) = split(/-/, $datepart);
    my($hour,$min,$sec) = split(/:/, $timepart);
    my $epoch = Time::Local::timegm($sec,$min,$hour,$day,$mon -1,$year -1900);
    $epoch ++ if $fractional && $fractional > 49;
    return $epoch;
}

sub LocalTimeStampToEpoch {
    my $timestamp = shift;
    my($datepart, $longtimepart) = split(/ /, $timestamp);
    my($timepart, $fractional) = split(/\./, $longtimepart);
    my($year,$mon,$day) = split(/-/, $datepart);
    my($hour,$min,$sec) = split(/:/, $timepart);
    my $epoch = Time::Local::timelocal($sec,$min,$hour,$day,$mon -1,$year -1900);
    $epoch ++ if $fractional && $fractional > 49;
    return $epoch;
}

sub EpochToTimeStamp {
    my $epoch = (exists $_[0]) ? $_[0] : time;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = gmtime($epoch);
    $year += 1900;
    $mon = sprintf("%02d", $mon + 1);
    $mday = sprintf("%02d", $mday);
    $hour = sprintf("%02d", $hour);
    $min = sprintf("%02d", $min);
    $sec = sprintf("%02d", $sec);
    my $timestamp = qq($year-$mon-$mday $hour:$min:$sec.49);
}

sub EpochToLocalTimeStamp {
    my $epoch = (exists $_[0]) ? $_[0] : time;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime($epoch);
    $year += 1900;
    $mon = sprintf("%02d", $mon + 1);
    $mday = sprintf("%02d", $mday);
    $hour = sprintf("%02d", $hour);
    $min = sprintf("%02d", $min);
    $sec = sprintf("%02d", $sec);
    my $timestamp = qq($year-$mon-$mday $hour:$min:$sec.49);
}

sub EpochToISOTimeStamp {
    my $epoch = (exists $_[0]) ? $_[0] : time;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = gmtime($epoch);
    $year += 1900;
    $mon = sprintf("%02d", $mon + 1);
    $mday = sprintf("%02d", $mday);
    $hour = sprintf("%02d", $hour);
    $min = sprintf("%02d", $min);
    $sec = sprintf("%02d", $sec);
    my $timestamp = qq($year-$mon-$mday) . 'T' . qq($hour:$min:$sec) . 'Z';
    return $timestamp;
}

sub TimeStampToLocalStamp {
    my $timestamp = shift;
    my $epoch = CP::TimeStampToEpoch($timestamp);
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime($epoch);
    $year += 1900;
    $mon = sprintf("%02d", $mon + 1);
    $mday = sprintf("%02d", $mday);
    $hour = sprintf("%02d", $hour);
    $min = sprintf("%02d", $min);
    $sec = sprintf("%02d", $sec);
    my $localstamp = qq($year-$mon-$mday $hour:$min:$sec);
    return $localstamp;
}

sub GetLocalTimeSerial {
    my $stamp = CP::TimeStampToLocalStamp(CP::EpochToTimeStamp);
    $stamp =~ s/[\-\s:]//g;
    return $stamp;
}

sub GetLocalTimeFileStamp {
    my $stamp = CP::GetLocalTimeSerial;
    $stamp =~ s/\.^.+$//;
    return $stamp;
}

#########################################################################################

package CP::Application::Config;

#########################################################################################
#
# Configure application
#
#########################################################################################
use CP::Perl;
use Cwd;
use CP::Constant qw( :application :log );

sub make_config {
    my ($class, %importconfig) = @_;

    my %configdefault = (
        appname             => { required => 1, default => undef },
        appshortname        => { required => 1, default => undef },
        vendorname          => { required => 1, default => undef },
        vendorshortname     => { required => 1, default => undef },
        productname         => { required => 1, default => undef },
        productshortname    => { required => 1, default => undef },
        appguid             => { required => 1, default => undef },
        prodguid            => { required => 1, default => undef },
        version             => { required => 0, default => '1.0.0.0' },
        comments            => { required => 0, default => '' },
        trademarks          => { required => 0, default => '' },
        copyright           => { required => 0, default => '' },
        helpfile            => { required => 0, default => '' },
        requireadmin        => { required => 0, default => 0 },
        apptype             => { required => 0, default => CP_APP_UNKNOWN },
        instance            => { required => 0, default => CP_INSTANCE_MULTIPLE },
        loglevel            => { required => 0, default => CP_LOG_LEVEL_NOTICE },
        supporturl          => { required => 0, default => '' },
        optionstrict        => { required => 0, default => 1 },
        optionextra         => { required => 0, default => {} },
        appclass            => { required => 1, default => undef },
        usethreads          => { required => 0, default => 0 },
        localresourcepath   => { required => 0, default => 'auto' },
        locallibpath        => { required => 0, default => 'auto' },
        configurewinconsole => { required => 0, default => 1 },
        guilogterminal      => { required => 0, default => 0 },
    );
    
    if( not exists($importconfig{appname}) ) {
        %importconfig = _autoconfigure();
    }
    
    my %params;
    
    # check all required configs are present
    while( my($key, $value) = each %configdefault ) {
        if( $value->{'required'} && (!defined($importconfig{$key}))) {
            die qq(required configuration value $key is not present);   
        } else {
            $params{$key} = $value->{default};
        }
    }
    
    while( my($key, $value) = each %importconfig ) {
        if( !defined($configdefault{$key}) ) {
            die qq(provided configuration value $key is not allowed);   
        } else {
            $params{$key} = $value;
        }
    }
    
    # expand out version string
    {
        my($major, $minor, $release, $build) = split(/\./, $params{version} );
        $params{versionmajor} = $major;
        $params{versionminor} = $minor;
        $params{versionrelease} = $release;
        $params{versionbuild} = $build;
    }
    
    # tell CP is is configured
    $CP::_ISWXAPP = ( $params{apptype} == CP_APP_WX ) ? 1 : 0;
    $CP::_ISCONFIGURED = 1;
    $CP::_CONFIG = \%params;
    #CP::_configure_winapi() if CP::IsWindows();
    
    # this will also add a console log if we are a console app
    CP::SetLogLevel($params{loglevel});
    require CP::Application::Packager;
    require CP if !$CP::_CPLOADED;
    
    # now we get our command line options
    require CP::Application::Options;
    
    # start threads before we load Wx
    require CP::Application::Threaded if $params{usethreads};
}

sub _autoconfigure {
    my %config;
    
    my $appenvscript = 'CP/Application/autoconfig.pl';
    
    if ( exists($ENV{CP_PERL_CUSTOM_CONFIG_SCRIPT}) && -f $ENV{CP_PERL_CUSTOM_CONFIG_SCRIPT} ) {
        $appenvscript = $ENV{CP_PERL_CUSTOM_CONFIG_SCRIPT};
    }
    {
        local $@;
        do $appenvscript;
        die $@ if $@;
    }
    
    %config = %CP::Application::Config::Custom::config;
    %CP::Application::Config::Custom::config = ();
    return %config;
}

1;
