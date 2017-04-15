#########################################################################################
# Package       Citrus::Dist::Create
# Description:  Citrus Distribution Helper
# Created       Wed Mar 28 14:34:22 2012
# SVN Id        $Id: Create.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Create;

#########################################################################################

use CP::Perl;
use Citrus::Dist::Utils;
use Citrus;
use CP;
use Cwd;
use CP::Language;
use File::Copy;
use Wx qw( :id );
use CP::Wx::ProgressTask;

require CP::Class;
use base qw( CP::Class );

__PACKAGE__->create_dual_accessors( qw( distname longdistname release signature outputfilebase
                                        outputfolder outputfile custompath makeoldstyle
                                        makenewstyle makenongui) );

sub new {
    my ($class, %params) = @_;
    $params{outputfilebase} = lc($params{distname}) . '-' . $params{signature};
    $params{outputfolder} ||= Citrus::RootPath() . '/distribution';
    if( !-d $params{outputfolder}) {
        mkdir($params{outputfolder}, 0755);
        die qq(Output folder $params{outputfolder} does not exists) if !-d $params{outputfolder}; 
    }
    my $self = $class->SUPER::new(\%params);
    $self->_check_prereq;
    my $utils = Citrus::Dist::Utils->new;
    my ($command, $archive) = $utils->get_compress_dist_command_and_file($self->outputfilebase );
    $self->outputfile( $archive );
    return $self;
}

sub _check_prereq {
    my $self = shift;
    if( CP::IsMac ) {
        # check for install_name_tool and otool;
        my $checkcommand = 'which install_name_tool';
        my $checkresult = qx($checkcommand);
        chomp($checkresult);
        unless( -x $checkresult && ( $checkresult =~ /install_name_tool$/ ) ) {
            die qq(The necessary XCode install tools are not installed for Citrus Perl. Install XCode from your MacOSX CDs or the App Store.);
        }
        $checkcommand = 'which otool';
        $checkresult = qx($checkcommand);
        chomp($checkresult);
        unless( -x $checkresult && ( $checkresult =~ /otool$/ ) ) {
            die qq(The necessary XCode library tools are not installed for Citrus Perl. Install XCode from your MacOSX CDs or the App Store.);
        }
    }
}

sub create_distribution {
    my $self = shift;
    #------------------------------------------------------------
    # our config
    #------------------------------------------------------------
    
    my @includepaths = qw(
        apps
        bin
        citrus
        html
        lib
        licences
        man
        site
        vendor
    );
    
    if( Citrus::CitrusOS() eq 'msw' ) {
        my $mingwroot = ( Citrus::Architecture() eq 'x64' ) ? 'mingw64' : 'mingw32';
        push @includepaths, $mingwroot;
    }
    
    my @createpaths = qw(
        cpan  
    );
    
    my @replacements = (
        [ qw( vendor/lib/auto/share/dist/Citrus/temp/Citrus.pm  lib/Citrus.pm )  ],  
    );
    
    my @remove = qw (
        vendor/lib/auto/share/dist/Citrus/app/config/wxapp.config
    );
    
    my $citrussource = 'vendor/lib/auto/share/dist/Citrus/temp/Citrus.pm';
    my $rootpath = Citrus::RootPath();
    my $distname = Citrus::DistName();
    
    
    my @targets;
    
    for my $incpath ( @includepaths ) {
        
        if( -e qq($rootpath/$incpath) ) {
            push( @targets, $incpath );
            CP::LogInfo( t('Package target directory added : %s', $incpath));
        }
    }
    
    my $utils = Citrus::Dist::Utils->new;
    
    my $tempfilebase = 'temp-distribution';
    my $tempfolder = Citrus::RootPath() . '/temp';
    my $tempdistfolder = $tempfolder . '/perl';
    
    my $targettempfile = qq($tempdistfolder/$tempfilebase);
    
    my @excludes = qw(  .DS_Store .svn .cvs );
    
    my ($command, $archive) = $utils->get_deflate_command_and_file($targettempfile, \@targets, \@excludes, 0 );
    
    my $pdlg = CP::Wx::ProgressTask->new(
        CP::TheApp->GetTopWindow
    );
    
    {
        my $task = Citrus::Dist::Create::TaskMakeTemp->new({
            tempfolder              => $tempfolder,
            tempdistfolder          => $tempdistfolder,
            archive                 => $archive,
        });
        
        $pdlg->AddTask($task);
    }
    
    {
        my $task = Citrus::Dist::Create::TaskMapFiles->new({
            tempdistfolder          => $tempdistfolder,
        });
        
        $pdlg->AddTask($task);
    }

    
    #----------------------------------------------------------------
    # Update the database file
    #----------------------------------------------------------------
    {
        my $task = Citrus::Dist::Create::UpdatePerlDB->new({
            tempfolder  => $tempfolder,
            perldbfile  => qq($tempdistfolder/vendor/lib/auto/share/dist/Citrus/app/res/data/perlinfodb.dat),
        });
        $pdlg->AddTask($task);
    }
    
    
    #----------------------------------------------------------------
    # Make amendments to distribution
    #----------------------------------------------------------------
    {
        my $task = Citrus::Dist::Create::TaskAmend->new({
            tempdistfolder          => $tempdistfolder,
            createpaths             => \@createpaths,
            replacements            => \@replacements,
            remove                  => \@remove,
            citrussource            => $citrussource,
            custompath              => $self->custompath,
        });
        $pdlg->AddTask($task);
    }
    
    #----------------------------------------------------------------
    # Remove GUI components if needed
    #----------------------------------------------------------------
    if( $self->makenongui ) {
        my $task = Citrus::Dist::Create::TaskNonGUI->new({
            tempdistfolder          => $tempdistfolder,
            tempfolder              => $tempfolder,
        });
        $pdlg->AddTask($task);
    }
       
    #----------------------------------------------------------------
    # Archive the distributions
    #----------------------------------------------------------------
    
    ($command, $archive) = $utils->get_compress_dist_command_and_file($self->outputfilebase,[ 'perl' ], undef, 0, $self->longdistname);
    
    if($self->makenewstyle) {
    
        my $task = CP::Wx::ProgressTask::Task::Archive->new({
            command                 => $command,
            commandpath             => $tempfolder,
            archive                 => $archive,
            mode                    => 'archive',
            errorpurgefiles         => [ $archive ],
            errorpurgedirectories   => [ $tempfolder ],
            successpurgefiles       => [],
            successpurgedirectories => [],
        });
        $pdlg->AddTask($task);
    }
    
    my $zipfile  = $self->outputfilebase . '.zip';
    my $zipneeded = ( CP::IsWindows() && $self->makenewstyle ) ? 0 : 1;
    
    if( $self->makeoldstyle && $zipneeded ) {
        
        $command = $utils->get_zip_command($zipfile, [ 'perl' ], undef, 0 );
        my $task = CP::Wx::ProgressTask::Task::Archive->new({
            command                 => $command,
            commandpath             => $tempfolder,
            archive                 => $zipfile,
            mode                    => 'archive',
            errorpurgefiles         => [ $zipfile ],
            errorpurgedirectories   => [ $tempfolder ],
            successpurgefiles       => [],
            successpurgedirectories => [],
        });
        $pdlg->AddTask($task);
    }
    if( $self->makeoldstyle ) {
        my $usfxfile = $self->outputfile;
        my $subst = ( CP::IsWindows ) ? '.exe' : '';
        $usfxfile =~ s/(\.tar\.gz|\.zip)$/$subst/i;
        
        my $usfxtask = Citrus::Dist::Create::TaskUSFX->new({
            targetexec              => $self->outputfolder . '/' . $usfxfile,
            sourcezip               => qq($tempfolder/$zipfile),
        });
        $pdlg->AddTask($usfxtask);
    }
    
    #----------------------------------------------------------------
    # Move to output folder and cleanup
    #----------------------------------------------------------------
    {
        my $task = Citrus::Dist::Create::TaskFinal->new({
            makenewstyle      => $self->makenewstyle,
            distfile          => $self->outputfolder . '/' . $self->outputfile,
            srcarchive        => qq($tempfolder/$archive),
            tempfolder        => $tempfolder,
        });
        $pdlg->AddTask($task);
    }
    
    my $result = $pdlg->RunTasks;
    $pdlg->Close;
    return ( $result == wxID_CANCEL ) ? 0 : 1;
}

#########################################################################################

package Citrus::Dist::Create::TaskMakeTemp;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use Citrus;

__PACKAGE__->create_dual_accessors( qw( tempfolder tempdistfolder archive ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $tempfolder     = $self->tempfolder;
    my $tempdistfolder = $self->tempdistfolder;
    try {
        my $infotext = t('Creating temporary working copy');
        $dlg->SetInfoText( $infotext );
        $dlg->Pulse( $infotext );
        $dlg->Update;
        if( -e $tempfolder ) {
            $dlg->Pulse( t('clearing existing temporary folder') );
            CP::PurgeDirectory($tempfolder) if -d $tempfolder;
            croak(t('Failed to clear temporary folder')) if -e $tempfolder;
        }
        
        unless( $error ) {
            mkdir($tempfolder, 0755);
            mkdir($tempdistfolder, 0755);
            croak(t('Failed to prepare temporary folder')) if !-e $tempdistfolder;
        }

    } catch {
        $error = $_;
    };
    
    if( $error ) {
        $dlg->Pulse( t('clearing temporary folder on error') );
        CP::PurgeDirectory($tempfolder) if -d $tempfolder;
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Dist::Create::TaskAmend;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use Citrus;

__PACKAGE__->create_dual_accessors( qw( tempdistfolder createpaths replacements remove citrussource custompath ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Amending distribution');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    $dlg->Update;
    my $tempdistfolder = $self->tempdistfolder;
    my $citrussource   = $self->citrussource;
    
    try {
    
        for my $path ( @{ $self->createpaths } ) {
            my $dirpath = qq($tempdistfolder/$path);
            mkdir($dirpath, 0755);
            open my $fh, '>', qq($dirpath/.exists) or croak(t('Failed creating additional path %s', $path));
            close($fh);
        }
        
        for my $repl ( @{ $self->replacements }  ) {
            my $source = Citrus::RootPath() . '/' . $repl->[0];
            my $target = $tempdistfolder . '/' . $repl->[1];
            my $filemode = ( -f $target ) ? (stat($target))[2] : 0444;
            chmod(0666, $target) if -f $target;
            unlink($target) if -f $target;
            File::Copy::copy($source, $target) or croak(t('Failed to copy %s to %s', $source, $target));
        }
        
        for my $trash ( @{ $self->remove }  ) {
            my $target = qq($tempdistfolder/$trash);
            chmod(0666, $target) if -f $target;
            unlink($target) if -f $target;
        }
        
        # Special citrus lib no longer needed
        #{
        #    my $csrcpath = Citrus::RootPath() . '/' . $citrussource;
        #    my $ctgtpath = $tempdistfolder . '/citrus/lib/Citrus.pm';
        #    if(-f $ctgtpath) {
        #        chmod(0644, $ctgtpath);
        #    }
        #    open my $citrusinfh, '<', $csrcpath or croak(t('Could not open %s : %s', $csrcpath, $!));
        #    open my $citrusoutfh, '>', $ctgtpath or croak(t('Could not open %s : %s', $ctgtpath, $!));
        #    while(<$citrusinfh>) {
        #        chomp;
        #        my $line = $_;
        #        if ( $line =~ /^#CITRUSGUARD$/ ) {
        #            print $citrusoutfh qq(1;\n\n);
        #            print $citrusoutfh q(__END__) . qq(\n\n);
        #            last;
        #        }
        #        print $citrusoutfh $line . qq(\n);
        #    }
        #    close($citrusinfh);
        #    close($citrusoutfh);
        #    chmod(0444, $ctgtpath);
        #}
        
        {
            my $customtarget = qq($tempdistfolder/bin/custominstallscript.pl);
            if( -f $customtarget) {
                chmod(0666, $customtarget);
                unlink($customtarget);
            }
            if( $self->custompath && -f $self->custompath ) {
                File::Copy::copy($self->custompath, $customtarget) or croak(t('Failed to create custom installscript : %s', $!));
            }
        }
        
    } catch {
        $error = $_;  
    };
    
    
    if( $error ) {
        $dlg->Pulse( t('clearing temporary folder on error') );
        CP::PurgeDirectory($tempdistfolder) if -d $tempdistfolder;
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Dist::Create::TaskNonGUI;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use Citrus;

__PACKAGE__->create_dual_accessors( qw( tempfolder tempdistfolder ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Removing GUI Components from Distribution.');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    $dlg->Update;
    my $tempdistfolder = $self->tempdistfolder;
    my $tempfolder = $self->tempfolder;
    try {
        
        my @removedirs = qw(
            citrus/lib/Wx
            citrus/lib/auto/Wx
            citrus/lib/Alien/wxWidgets
            citrus/lib/auto/Alien/wxWidgets
            vendor/lib/Wx
            vendor/lib/auto/Wx
            vendor/lib/Alien/wxWidgets
            vendor/lib/auto/Alien/wxWidgets
            vendor/lib/Tk
            vendor/lib/auto/Tk
            vendor/lib/auto/share/dist/Citrus/app/res/help
            vendor/lib/auto/share/dist/Citrus/app/res/image
            vendor/lib/auto/share/dist/Wx-PdfDocument
        );
        
        my @removefiles = qw(
            apps/scripts/citrusutils.xpl
            vendor/bin/tkjpeg
            vendor/bin/tkjpeg.pl
            vendor/bin/tkjpeg.bat
            vendor/bin/tkmore
            vendor/bin/tkmore.pl
            vendor/bin/tkmore.bat
            vendor/bin/tkpod
            vendor/bin/tkpod.pl
            vendor/bin/tkpod.bat
            vendor/bin/tkxmlview
            vendor/bin/tkxmlview.pl
            vendor/bin/tkxmlview.bat
            vendor/bin/widget
            vendor/bin/widget.pl
            vendor/bin/widget.bat
            vendor/bin/wxactivex_template
            vendor/bin/wxactivex_template.pl
            vendor/bin/wxactivex_template.bat
            vendor/bin/wxperl_demo
            vendor/bin/wxperl_demo.pl
            vendor/bin/wxperl_demo.bat
            vendor/bin/wxperl_overload
            vendor/bin/wxperl_overload.pl
            vendor/bin/wxperl_overload.bat
            vendor/lib/Wx.pm
            vendor/lib/Alien/wxWidgets.pm
            vendor/lib/Tk.pm
            vendor/lib/Citrus/WxBundle.pm

        );
        
        if(CP::IsMac) {
            push @removedirs,  (
                'bin/Citrus Perl Utilities.app'
            );
        } elsif(CP::IsWindows) {
            push @removefiles, (
                'bin/citrusutils.exe'
            );
        } else {
            push @removefiles, (
                'bin/citrusutils'
            );
        }
        
        for my $path ( @removedirs ) {
            my $dirpath = qq($tempdistfolder/$path);
            $dlg->Pulse( t('Clearing Folder %s', $path) );
            $dlg->Update;
            if( -d $dirpath ) {
                CP::PurgeDirectory($dirpath);
            }
        }
        
        for my $filename ( @removefiles ) {
            my $filepath = qq($tempdistfolder/$filename);
            $dlg->Pulse( t('Removing File %s', $filepath) );
            $dlg->Update;
            if(-e $filepath ) {
                chmod(0644, $filepath);
                unlink($filepath);
            }
        }
        
    } catch {
        $error = $_;  
    };
    
    
    if( $error ) {
        $dlg->Pulse( t('clearing temporary folder on error') );
        CP::PurgeDirectory($tempfolder) if -d $tempfolder;
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Dist::Create::TaskFinal;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use Citrus;

__PACKAGE__->create_dual_accessors( qw( srcarchive distfile tempfolder makenewstyle) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Creating final distribution');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    $dlg->Update;
    
    my $tempfolder = $self->tempfolder;
    my $distfile   = $self->distfile;
    my $srcarchive = $self->srcarchive;
    
    try {
        if($self->makenewstyle) {
            if( -f $distfile ) {
                chmod(0644, $distfile);
                unlink $distfile;
            }
            
            File::Copy::copy($srcarchive, $distfile) or croak(t('Failed to copy %s to %s', $srcarchive, $distfile));
        }
    } catch {
        $error = $_;  
    };
    
    CP::PurgeDirectory($tempfolder) if -d $tempfolder;
    
    if( $error ) {
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Dist::Create::TaskMapFiles;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Cwd;
use Citrus;
use Citrus::Dist::Utils::Constant qw( :matchpath );
use Citrus::Dist::Config;
use File::Copy::Recursive;

our $VERSION = '0.02';

__PACKAGE__->create_dual_accessors( qw( tempdistfolder ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Copying Distribution Files');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    my @results;
    try {
        my $utils = Citrus::Dist::Utils->new;
        croak(t('User cancelled')) unless $dlg->Pulse( t('Creating File List') );
        $dlg->Update;
        my $oldpath = Citrus::CreatePath();
        my @subdirs = qw( apps bin citrus dll html lib man site vendor mingw32 mingw64 );
        
        my $files = $utils->map_tree( Citrus::RootPath(), \@subdirs);
        
        my @symlinks;
        my $rootpath = Citrus::RootPath();
        
        for my $filename ( @$files ) {
            next if $filename =~ /\.(dll\.[A-Z]{3}|DS_Store|svn|cvs|bak)$/;
            my $sourcefilepath = $rootpath . '/' . $filename;
            my $targetfilepath = $self->tempdistfolder . '/' . $filename;
            croak(t('User cancelled')) unless $dlg->Pulse( t('Copying %s', $filename) );
            $dlg->Update;
            # check symlink
            if( -l $sourcefilepath ) {
                my $realfile = readlink( $sourcefilepath );
                my @paths = split(/\//, $sourcefilepath);
                my $symfile = pop @paths;
                my $directory = ( @paths ) ? join( '/', @paths ) : '';
                push( @symlinks, [ $directory, $realfile, $symfile ] );
            } else {
                my $result = $utils->match_path($sourcefilepath, $oldpath);
                if( $utils->mode_has_flag( $result, CITRUS_MATCHPATH_UPDATE ) ) {
                    push( @results, $filename );
                }
                #my $fmode = (stat($sourcefilepath))[2];
                File::Copy::Recursive::fcopy($sourcefilepath, $targetfilepath);
                #chmod($fmode, $targetfilepath);
            }
        }
        
        # store the info
        my $mapfile = $self->tempdistfolder . '/vendor/lib/auto/share/dist/Citrus/config/relocate.map';
        if( -f $mapfile ) {
            chmod(0644, $mapfile);
            unlink $mapfile;
        }
        {
            open my $fh, '>', $mapfile or croak(t('Failed to open %s : %s', $mapfile, $!));
            for my $relfile ( @results ) {
                print $fh qq(FILE:$relfile\n);
            }
            for my $symlink( @symlinks) {
                print $fh qq(SYMLINK:$symlink->[0],$symlink->[1],$symlink->[2]\n);
            }
            close($fh);
        }
        
        $dlg->Pulse( t('File Copying Complete') );
        $dlg->Update;
    } catch {
        $error = $_;  
    };
    
    if( $error ) {
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}


#########################################################################################

package Citrus::Dist::Create::TaskUSFX;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );
use Citrus::Dist::Utils;

__PACKAGE__->create_dual_accessors( qw( targetexec sourcezip ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Creating Self Extracting Executable');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    $dlg->Update;
    try {
        if( -f $self->targetexec ) {
            chmod(0644, $self->targetexec);
            unlink $self->targetexec;
        }
        my $utils = Citrus::Dist::Utils->new;
        $utils->create_usfx($self->targetexec, $self->sourcezip);
        
    } catch {
        $error = $_;  
    };
    
    if( $error ) {
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}

#########################################################################################

package Citrus::Dist::Create::UpdatePerlDB;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Wx::ProgressTask::Task );


__PACKAGE__->create_dual_accessors( qw( perldbfile tempfolder ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $dlg = $self->get_progressdialog;
    my $infotext = t('Updating PerlDB Data.');
    $dlg->SetInfoText( $infotext );
    $dlg->Pulse( $infotext );
    $dlg->Update;
    my $tempfolder = $self->tempfolder;
    my $perldbfile = $self->perldbfile;
    try {
        require DBI;
        require DBD::SQLite;
        
        my $dbh = DBI->connect(
            "dbi:SQLite:dbname=$perldbfile","","",
            {
                PrintError => 1,
                RaiseError => 1,
                sqlite_use_immediate_transaction => 1,
                sqlite_unicode => 1,
            }
        );
        
        
        my $sql = q(update config_values set config_value = ? where config_name = ?);
        my $sth = $dbh->prepare($sql);
        for( ['','mingwgccpath'],
             ['1','catalogdate'],
             ['1970-01-01 00:00:00','catalogversion'],
             [' ','remoteurl'],
            ) {
            $sth->execute(@$_);
        }
        $sth->finish;
        $dbh->disconnect;
    } catch {
        $error = $_;  
    };
    
    
    if( $error ) {
        $dlg->Pulse( t('clearing temporary folder on error') );
        CP::PurgeDirectory($tempfolder) if -d $tempfolder;
        $dlg->task_error( $error );
    } else {
        $dlg->next_task;
    }
}


1;
