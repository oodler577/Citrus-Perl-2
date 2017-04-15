#########################################################################################
# Package       Citrus::VendorPack
# Description:  Vendor Packages
# Created       Tue Oct 02 20:38:50 2012
# SVN Id        $Id: VendorPack.pm 193 2013-05-19 04:18:51Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack;

#########################################################################################

use CP::Perl;
use CP::Language;
use Citrus;
use File::Copy;
use CP;

sub new {
    my $class = shift;
    
    my @registeredpacks = (
        'Build',
        'Core',
        'Vendor',
        'Citrus',
        'Exec',
        'Crypto',
        'Network',
        'Database',
        #'Tk',
        #'GD',
        'Packager',
        'Updates',
    );
    
    my @wx28packs = (
        'WxBundle28',
        'WxWidgets28',
        'Wx28',
        'WxExtra28',
    );
    
    my @wx30packs = (
        'WxBundle30',
        'WxWidgets30',
        'Wx30',
        'WxExtra30',
    );
    
    my %buildtimeversions = (
        'Build'        => 3,
        'Core'         => 3,
        'Vendor'       => 3,
        'Citrus'       => 10,
        'Exec'         => 4,
        'Crypto'       => 3,
        'Network'      => 3,
        'Database'     => 3,
        #'Tk'           => 3,
        #'GD'           => 3,
        'Packager'     => 1,
        'Updates'      => 1,
        'WxBundle28'   => 4,
        'WxWidgets28'  => 4,
        'Wx28'         => 6,
        'WxExtra28'    => 3,
        'WxBundle30'   => 4,
        'WxWidgets30'  => 4,
        'Wx30'         => 6,
        'WxExtra30'    => 3,
    );
    
    my $defaultwidgets;
    
    if( Citrus::Flavour() !~ /(universal|el3)/ ) {
        push( @registeredpacks, @wx30packs );
        $defaultwidgets = '30';
    } else {
        push( @registeredpacks, @wx28packs );
        $defaultwidgets = '28';
    }
    
    my $self = bless {
        regpacks         => \@registeredpacks,
        defaultwidgets   => $defaultwidgets,
        localrepository  => Citrus::RootPath() . '/localrepo/repoindex.txt',
        remoterepository => 'www.citrusperl.com/repository/' . Citrus::Signature() . '/repoindex.txt',
        repodata         => {},
        buildversions    => \%buildtimeversions,
        packagestore     => Citrus::RootPath() . '/pkgstore',
    }, $class;
    return $self;
}

sub get_package_store {
    my $self = shift;
    mkdir( $self->{packagestore}, 0755) if !-d $self->{packagestore};
    return $self->{packagestore};
}

sub get_package_filepath {
    my($self, $packagebase, $version) = @_;
    my $pack = $self->get_object_for_packagebase($packagebase);
    return $self->get_package_store . '/' . $pack->get_versionedexec_name( $version );
}

sub get_package_filename {
    my($self, $packagebase, $version) = @_;
    my $pack = $self->get_object_for_packagebase($packagebase);
    return $pack->get_versionedexec_name( $version );
}

sub cache_local_package {
    my($self, $packagebase, $version) = @_;
    my $targetfilepath = $self->get_package_filepath($packagebase, $version);
    my $targetfilename = $self->get_package_filename($packagebase, $version);
    unlink($targetfilepath) if -e $targetfilepath;
    my $localrepofile = Citrus::RootPath() . '/localrepo/' . $targetfilename;
    
    if( -f $localrepofile ) {
        File::Copy::copy($localrepofile,  $targetfilepath) or croak(t('Failed to copy %s', $targetfilename));
        chmod(0755, $targetfilepath);
        return 1;
    }
    
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    my $downloadurl = $db->get_config_value('remoteurl') . '/' . $targetfilename;
    
    require CP::Wx::Download;
    my $dl = CP::Wx::Download->new;
    $dl->url( $downloadurl );
    my $repofile = $dl->download;
    if( !$repofile ) {
        croak(t('Could not download the remote repository file.'));
    }
    
    File::Copy::copy($repofile, $targetfilepath) or croak(t('Failed to copy download for %', $targetfilename));
    chmod(0755, $targetfilepath);
    unlink($repofile);
}

sub read_repository {
    my $self = shift;
    my $safedata = $self->{repodata};
    $self->{repodata} = {};
    try {
        if( -f $self->{localrepository} ) {
            $self->_read_local_repository;
        } else {
            $self->_read_remote_repository;
        }
        
        require Citrus::Utils::PerlDB;
        my $db = Citrus::Utils::PerlDB->new;
        
        foreach my $pname (sort keys( %{ $self->{repodata}->{packages} } )) {
            
            my $data = $self->{repodata}->{packages}->{$pname};
            $db->update_available_package_info($pname, $data->{version}, $data->{filename} );
        }
        $db->set_config_value('remoteurl', $self->{repodata}->{remotebase});
        $db->set_config_value('catalogdate', time);
        $db->set_config_value('catalogversion', CP::EpochToLocalTimeStamp($self->{repodata}->{version}));
    } catch {
        CP::LogError(t('Repository read failed: %s', $_));
        $self->{repodata} = $safedata;
    };
}

sub _read_repository_file {
    my($self, $filename) = @_;
    
    my $badline;
    
    open my $fh, '<', $filename or die qq(Could not open $filename);
    while(<$fh>) {
        chomp;
        my $line = $_;
        $line =~ s/^\s+//;
        $line =~ s/\s+$//;
        next if !$line;
        next if $line =~ /^#/;
        if( $line =~ /^REMOTEBASE:(.+)$/ ) {
            $self->{repodata}->{remotebase} = $1;
            next;
        }
        if( $line =~ /^PACKAGE:([^,]+),([^,]+),(\d+)$/ ) {
            $self->{repodata}->{packages}->{$1} = { filename => $2, version => $3 };
            next;
        }
        if( $line =~ /^VERSION:(.+)$/ ) {
            $self->{repodata}->{version} = $1;
            next;
        }
        $badline = $line;
        last;
    }
    close( $fh );
    die qq(Unrecognised line in repository index : $badline) if $badline;
}

sub _read_local_repository {
    my $self = shift;
    $self->_read_repository_file( $self->{localrepository} );
}

sub _read_remote_repository {
    my $self = shift;
    require CP::Wx::Download;
    my $dl = CP::Wx::Download->new;
    $dl->url( $self->{remoterepository} );
    my $repofile = $dl->download;
    if( !$repofile ) {
        croak(t('Could not download the remote repository index file.'));
    }
    $self->_read_repository_file( $repofile );
    unlink( $repofile );
}

sub get_package_list {
    return @{ $_[0]->{regpacks} };
}

sub get_default_widgets { $_[0]->{defaultwidgets}; }

sub get_buildtime_version {
    my ($self, $package) = @_;
    return 1 if $package eq 'Test';
    die qq(Package $package is not known) if not exists($self->{buildversions}->{$package});
    return $self->{buildversions}->{$package};
}

sub create_local_repository {
    my $self = shift;
    
    my $packindex = {};
    
    my $repodir = Citrus::RootPath() . '/localrepo';
    mkdir($repodir, 0755) if !-d $repodir;
    CP::PurgeDirectory($repodir, 1);
    for my $packbase ( $self->get_package_list ) {
        my $package = $self->get_object_for_packagebase($packbase);
        my $packagefile = $package->get_createexec_name;
        my $srcpackagepath = Citrus::RootPath() . '/packagedist/' . $packagefile;
        die qq(Package file $packagefile not found) if !-f $srcpackagepath;
        my $tgtpackagepath = qq($repodir/$packagefile);
        File::Copy::copy($srcpackagepath,$tgtpackagepath) or die qq(Failed to copy $packagefile to repository);
        
        $packindex->{$packbase} = {
            filename => $packagefile,
            version  => $package->buildversion,
        };
    }
    
    # write the index
    
    my $output = 'REMOTEBASE:http://sourceforge.net/projects/citrusperl/files/packageupdates/' . Citrus::Signature() . qq(\n);
    $output .= 'VERSION:' . time() . qq(\n);
    
    foreach my $packname( sort keys(%$packindex ) ) {
        $output .= qq(PACKAGE:$packname,$packindex->{$packname}->{filename},$packindex->{$packname}->{version}\n);
    }
    
    open my $fh, '>', $self->{localrepository} or die qq(Could not open $self->{localrepository} : $!);
    print $fh $output;
    close($fh);
    
}

sub get_package_details {
    my $self = shift;
    my @details = ();
    for my $packbase ( $self->get_package_list ) {
        my $package = $self->get_object_for_packagebase($packbase);
        my $packagefile = $package->get_createexec_name;
        my $packlist = $package->get_packlist_filepath;
        my $installed = ( -f $packlist ) ? $package->buildversion : 0;
        push( @details, {
            name => $packbase,
            filename => $packagefile,
            version => $package->buildversion,
            installed => $installed
            }
        );
    }
    return \@details;
}

sub get_object_for_packagebase {
    my ($self, $pbase) = @_;
    my $vpackclass = 'Citrus::VendorPack::' . $pbase;
    $vpackclass->require;
    return $vpackclass->new;
}

1;
