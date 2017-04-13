#########################################################################################
# Package       Citrus::Dist::Relocate
# Description:  Citrus Distribution Helper
# Created       Wed Mar 28 14:34:22 2012
# SVN Id        $Id: Relocate.pm 188 2013-04-04 08:08:36Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Dist::Relocate;

#########################################################################################

use CP::Perl;
use Citrus::Dist::Utils;
use Citrus;
use CP;
use Cwd;
use CP::Language;
use File::Copy;

require CP::Class;
use base qw( CP::Class );

__PACKAGE__->create_dual_accessors( qw( perlroot maxpath replaceroot) );

sub new {
    my ($class, %params) = @_;
    
    # get the location of our Perl;
    my $perlroot = Cwd::realpath( $^X );
    
    my $ismacapp = ( ($^O =~ /darwin/ ) && ( $perlroot =~ /\.app\/Contents\/MacOS\/[^\/]+$/) ) ? 1 : 0;
    
    $perlroot =~ s/[\\\/][^\\\/]+[\\\/][^\\\/]+$//;
    if( $^O =~ /^mswin/i ) {
        $perlroot =~ s/\\/\//g;
    }
    if( $ismacapp ) {
        $perlroot =~ s/[\\\/][^\\\/]+[\\\/][^\\\/]+[\\\/][^\\\/]+$//;
    }
    
    my @pathparts = split(/[\\\/]/, $perlroot);
    
    $params{perlroot}    = $perlroot;
    $params{replaceroot} = $perlroot;
    $params{maxpath}     = length(Citrus::BuildPath());
    
    my $self = $class->SUPER::new(\%params);
    $self->_check_prereq;
    return $self;
}

sub install_perl {
    my $self = shift;
        
    #----------------------------------------
    # Check For spaces
    #----------------------------------------
    my $installpath = $self->replaceroot;
    if(CP::IsWindows) {
        $installpath = Win32::GetLongPathName( $installpath );
        $installpath =~ s/\\/\//g;
    }
    if( $installpath =~ /\s/ ) {
        croak(t('This Perl cannot be installed to a path with spaces'));
    }
    
    #----------------------------------------
    # Check installpath is OK
    #----------------------------------------
    my $replength = length($installpath);
    if( $replength > $self->maxpath ) {
        croak(t('The installation path length of %s characters is too long. The maximum installation path length is %s characters.', $replength, $self->maxpath ));
    }
    
    #----------------------------------------
    # Relocate Perl
    #----------------------------------------
    
    my $task1 = Citrus::Dist::Relocate::TaskRelocate->new({
        newpath  => $installpath,
        maxpath  => $self->maxpath,
        perlroot => $self->perlroot, 
    });
    
    $task1->run_task;
    
    my $task2 = Citrus::Dist::Relocate::TaskCustom->new({ installpath => $installpath });
    
    $task2->run_task;
    
    return 1;
}

sub _check_prereq {
    my $self = shift;
    if( CP::IsMac ) {
        # check for install_name_tool and otool;
        my $checkcommand = 'which install_name_tool';
        my $checkresult = qx($checkcommand);
        chomp($checkresult);
        unless( -x $checkresult && ( $checkresult =~ /install_name_tool$/ ) ) {
            croak qq(The necessary XCode install tools are not installed for Citrus Perl. Install XCode from your MacOSX CDs or the App Store.);
        }
        $checkcommand = 'which otool';
        $checkresult = qx($checkcommand);
        chomp($checkresult);
        unless( -x $checkresult && ( $checkresult =~ /otool$/ ) ) {
            croak t('The necessary XCode library tools are not installed for Citrus Perl. Install XCode from your MacOSX CDs or the App Store.');
        }
        
        my $sdkutil = Citrus::Dist::Utils->new();
        my $osxsdk  = $sdkutil->get_macosxsdk;
        
        unless( -d $osxsdk ) {
            croak(t('The necessary SDK is not installed. Install XCode from your MacOSX CDs or the App Store'));
        }
    }
}

#########################################################################################

package Citrus::Dist::Relocate::TaskRelocate;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Class);
use Cwd;
use Citrus;
use Citrus::Dist::Utils::Constant qw( :matchpath );
use Citrus::Dist::Config;

__PACKAGE__->create_dual_accessors( qw( newpath maxpath perlroot) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    return $self;
}

sub run_task {
    my $self = shift;
    my $error;
    my $infotext = t('Relocating Perl');
    CP::LogInfo( $infotext );
  
    try {
        my $utils = Citrus::Dist::Utils->new;
        my $oldpath = Citrus::CreatePath();
        my $newpath = $self->newpath;
        my @mapfiles;
        my $relocatemap = $self->newpath . '/vendor/lib/auto/share/dist/Citrus/config/relocate.map';
        {
            open my $fh, '<', $relocatemap or croak(t('Failed to open %s : %s', $relocatemap, $!));
            while(<$fh>) {
                chomp;
                push(@mapfiles, $_) if $_;
            }
            close($fh);
        }
        for my $mappedfile ( @mapfiles ) {
            if($mappedfile =~ /^FILE:(.+)$/) {
                my $filename = $1;
                my $filepath = $self->newpath . '/' . $filename;
                CP::LogInfo( t('Relocating %s', $filename) );
                my $result = $utils->replace_path($filepath, $oldpath, $self->newpath);
            } elsif($mappedfile =~ /^SYMLINK:([^,]+),([^,]+),([^,]+)$/) {
                my $directory = $1;
                my $realfile  = $2;
                my $symlink   = $3;
                
                $directory =~ s/^\Q$oldpath\E/$newpath/;
                $realfile =~ s/^\Q$oldpath\E/$newpath/;
                chdir($directory);
                symlink($realfile, $symlink);
                chdir($self->perlroot);
            }
        }
        my $maincpfile = $self->newpath . '/lib/Citrus.pm';
        my $altcpfile  = $self->newpath . '/citrus/lib/Citrus.pm';
        # fix the main Citrus
        CP::LogInfo( t('Writing Configuration Files') );
        my $configobj = Citrus::Dist::Config->new;
        my $config = $configobj->get_config;
        $config->{CreatePath} = $self->perlroot;
        $config->{Relocated} = 1;
        $config->{RootPath}  = $self->newpath;
        
        if(CP::IsMac()){
            my $sdkutil = Citrus::Dist::Utils->new();
            my $osxsdk  = $sdkutil->get_macosxsdk;
            my $citrussdk = $config->{OSXSDK};
            if( $osxsdk ne $citrussdk ) {
                $config->{OSXSDK} = $osxsdk;
                for my $file ( qw( /lib/Config.pm /lib/Config_heavy.pl ) ) {
                    my $filepath = $self->newpath . $file;
                    $utils->replace_path($filepath, $citrussdk, $osxsdk);
                    $utils->osx_dump_i386( $file ) if $utils->get_macosx_dumpi386;
                }
            }
        }
        
        $configobj->write_config($config, $maincpfile);
        #--------------------------------
        # fix the alt Citrus.pm in citrus
        #---------------------------------
        if(0){
            chmod(0644, $altcpfile);
            open my $citrusinfh, '<', $maincpfile or croak(t('Could not open %s : %s', $maincpfile, $!));
            open my $citrusoutfh, '>', $altcpfile or croak(t('Could not open %s : %s', $altcpfile, $!));
            while(<$citrusinfh>) {
                chomp;
                my $line = $_;
                if ( $line =~ /^#CITRUSGUARD$/ ) {
                    print $citrusoutfh qq(1;\n\n);
                    print $citrusoutfh q(__END__) . qq(\n\n);
                    last;
                }
                print $citrusoutfh $line . qq(\n);
            }
            close($citrusinfh);
            close($citrusoutfh);
            chmod(0444, $altcpfile);
        }
        CP::LogInfo( t('Configuration Files Complete') );
    } catch {
        $error = $_;  
    };
    
    if( $error ) {
        croak( $error );
    }
}

#########################################################################################

package Citrus::Dist::Relocate::TaskCustom;

#########################################################################################
use CP::Perl;
use CP::Language;
use base qw( CP::Class );
use Citrus;

__PACKAGE__->create_dual_accessors( qw( installpath script ) );

sub new {
    my $class = shift;
    my $self = $class->SUPER::new( @_ );
    $self->script( $self->installpath . '/bin/custominstallscript.pl' );
    return $self;
}

sub run_task {
    my $self = shift;
    my $infotext = t('Running Custom Install Script');
    CP::LogInfo( $infotext );
    
    my $perl = $self->installpath . '/bin/perl';
    
    if ( -f $self->script ) {
        my $params = [ $perl, $self->script ];
        system(@$params) and croak(t('Failed to run final install script'));
    } else {
        CP::LogInfo( t('No Custom Install Script Found') );
    }

    if( -f $self->script )  {
        chmod(0644, $self->script);
        unlink $self->script;
    }
    
}

1;
