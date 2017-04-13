#########################################################################################
# Package       Citrus::VendorPack::Base
# Description:  Base Module for Vendor Packs
# Created       Tue Oct 02 20:35:02 2012
# SVN Id        $Id: Base.pm 185 2013-04-03 04:45:58Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Base;

#########################################################################################

use CP::Perl;
use CP::Class;
use base qw( CP::Class );
use Citrus::Dist::Utils;
use Storable;
use Cwd;
use ExtUtils::Install ();
use CP::Language;
use Citrus::VendorPack;
use File::Temp;
use File::Slurp;

__PACKAGE__->create_accessors( qw(
    modulelist
    packname
    description
    conflicts
    wxwidgets
    requires
    signature
    installpath
    skipinstall
    buildversion
    packagebase
    can_remove
    remove_obsolete
    running_test
));

sub new {
    my $class = shift;
    my $params = shift;
    $params->{modulelist}  ||= [];
    $params->{conflicts}   ||= [];
    $params->{requires}    ||= [];
    $params->{wxwidgets}   ||= ( Citrus::Flavour() eq 'el3' ) ? '2.8.10' : '2.8.12';
    $params->{installpath} ||= 'vendorlib';
    $params->{skipinstall} ||= 0;
    $params->{remove_obsolete} ||= 0;
    $params->{can_remove} = 1 if not exists($params->{can_remove});
    $params->{packagebase} = $class;
    $params->{packagebase} =~ s/^citrus::vendorpack:://i;
    my $packsig = $class;
    $packsig =~ s/^Citrus::VendorPack::/pkg-/;
    $packsig .= '-' . Citrus::Signature();
    $packsig =~ s/-\d{3}$//;
    $packsig =~ s/::/-/g;
    $params->{signature} = lc($packsig);
    
    my $packmaster = Citrus::VendorPack->new;
    $params->{buildversion} = $packmaster->get_buildtime_version($params->{packagebase});
    
    my $self = $class->SUPER::new( $params );
    
    return $self;
}

sub can_build {
    return 1;
}

sub get_modulelist {
    return @{ $_[0]->modulelist; }
}

sub get_createexec_name {
    my $self = shift;
    my $version = $self->get_packager_version;
    return $self->signature . qq(-${version}.exe);
}

sub get_versionedexec_name {
    my ($self, $version) = @_;
    return $self->signature . qq(-${version}.exe);
}

sub get_packager_version {
    my $self = shift;
    return $self->buildversion;
}

sub create_package {
    my $self = shift;
    
    return if $self->running_test;
    
    my $execfilename = $self->get_createexec_name;
    my $distdir = Citrus::RootPath() . '/packagedist';
    mkdir($distdir, 0755) if !-d $distdir;
    my $execfullpath = qq($distdir/$execfilename);
    
    #------------------------------------------
    # clear the dist dir of any prior version.
    #------------------------------------------
    my $signature = $self->signature;
    
    opendir(PDISTDIR, $distdir);
    my @priorfiles = grep { /^$signature/  } readdir(PDISTDIR);
    closedir(PDISTDIR);
    
    for my $priorfile ( @priorfiles ) {
        my $filepath = qq($distdir/$priorfile);
        unlink($filepath);
        die qq(Failed to unlink $priorfile) if -e $filepath;
    }
    
    #------------------------------------------
    # write the info file
    #------------------------------------------
    
    my $infofile = Citrus::RootPath() . '/package/' . $self->get_info_filename;
    
    my $infodata = {
        rootpath => Citrus::RootPath(),
        version  => $self->get_packager_version,
    };
    
    Storable::lock_nstore($infodata, $infofile);
    
    #------------------------------------------
    # package up the packgage sub dir
    #------------------------------------------
    
    my $podfile = Citrus::RootPath() . '/package/lib/perllocal.pod';
    chmod(0755, $podfile);
    unlink( $podfile );
    
    my $utils = Citrus::Dist::Utils->new;
    my $ziptempfile = Citrus::RootPath() . '/pkgtemp.zip';
    unlink( $ziptempfile );
    my $zipcommand = $utils->get_zip_command( $ziptempfile, [ 'package' ], undef, 1 );
    my $returndir = getcwd();
    chdir( Citrus::RootPath() );
    print qq(RUNNING $zipcommand\n);
    system($zipcommand) and die qq(Failed to zip package content);
    $utils->create_usfx($execfullpath, $ziptempfile);
    unlink( $ziptempfile );
}

sub get_packlist_filepath {
    my $self = shift;
    my $location = ( $self->installpath eq 'privlib' ) ? '/' : '/vendor/';
    return Citrus::RootPath() . $location . 'lib/auto/Citrus/VendorPack/' . $self->packagebase . '/.packlist';
}

sub get_info_filename {
    my $self = shift;
    return $self->signature . '.cpackinfo';
}

sub install_standard_package {
    my( $self, $version ) = @_;
    return $self->install_package(
        Citrus::VendorPack->new->get_package_store(),
        $version
    );
}

sub get_available_version {
    my $self = shift;
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    my $data = $db->get_package($self->packagebase);
    return $data->{available_version};
}

sub install_package_fixup {
    my($self, $packagepath, $frompath, $fromrootpath, $topath, $torootpath) = @_;
    # override if necessary in individual packs
    return 1;
}

sub install_package {
    my( $self, $packagedirpath, $version ) = @_;
    
    my %obsolete = ();
    my $packlistfile = $self->get_packlist_filepath;
    
    #--------------------------------------------
    # Installing a non-removable package
    #--------------------------------------------
    
    if( !$self->can_remove && $self->remove_obsolete ) {
        # we want to remove any files no longer in
        # this distribution 
        if( -f $packlistfile ) {
            open my $fh, '<', $packlistfile or die qq(Could not open $packlistfile);
            while(<$fh>) {
                chomp;
                my $fname = $_;
                next if !-e $fname;
                $fname =~ s/\\/\//g;
                $fname = lc($fname) if CP::IsWindows();
                $obsolete{$fname} = 1;
            }
            close($fh);
        }
    }
    
    #--------------------------------------------
    # Main installation
    #--------------------------------------------
    
    my $utils = Citrus::Dist::Utils->new;
    my $targetdir = $utils->get_local_tempdir;    
    my $execname = $self->get_versionedexec_name($version);
    my $packagepath = qq($packagedirpath/$execname);
    die qq(Package file $execname does not exist) if !-f $packagepath;
    chmod(0775, $packagepath);
    my $command = qq($packagepath -qo -d\"$targetdir\");
    system($command) and die qq(Failed to extract package $packagepath);
    my $infofile = qq($targetdir/package/) . $self->get_info_filename;
    my $packagedata = Storable::lock_retrieve($infofile);
    chmod(0755, $infofile );
    unlink($infofile);
    
    my $frompath = qq($packagedata->{rootpath}/package);
    my $fromrootpath = qq($packagedata->{rootpath}); # we also have to change this because modules and
                                                     # binaries may link / point to something else in
                                                     # the tree
    
    my $topath = ( $self->installpath eq 'privlib' ) ? Citrus::RootPath() : Citrus::RootPath() . '/vendor';
    my $torootpath = Citrus::RootPath();
    
    my @symlinks = ();
    my @sympacklist = ();
    {
        my $mapfiles = $utils->map_tree( $targetdir, [ 'package' ] );
        for my $file( @$mapfiles ) {
            my $filepath = qq($targetdir/$file);
            if( -l $filepath ) {
                my $realfile = readlink( $filepath );
                if( $realfile =~ /^\// ) {
                    $realfile =~ s/^\Q$frompath\E/$topath/;
                }
                my @paths = split(/\//, $file);
                shift @paths; #drop package
                my $symfile = pop @paths;
                my $directory = ( @paths ) ? join('/', ( $topath, @paths )) : $topath;
                push( @symlinks, [ $directory, $realfile, $symfile ] );
                unlink($filepath);
                push(@sympacklist, join('/', ( $topath, @paths, $symfile)));
            } else {
            	$utils->replace_path( $filepath, $frompath, $topath );
                $utils->replace_path( $filepath, $fromrootpath, $torootpath ) if $fromrootpath ne $torootpath;
            }
        }
    }
    
    $self->install_package_fixup( qq($targetdir/package), $frompath, $fromrootpath, $topath, $torootpath);
    
    if( -f $packlistfile ) {
        chmod(0644, $packlistfile);
        unlink($packlistfile);
    }
    
    # scope local %ENV
    {
    
        my @deletenv = qw(
            EU_INSTALL_SITE_SKIPFILE
            PERL_INSTALL_ROOT
            EU_INSTALL_IGNORE_SKIP
            EU_INSTALL_ALWAYS_COPY
            EU_ALWAYS_COPY
        );
        
        delete local @ENV{ @deletenv };

        $ExtUtils::Install::MUST_REBOOT = undef;
        
        my $symlistfile = undef;
        
        if( @sympacklist ) {
            my $symfh = File::Temp->new(  UNLINK => 0 );
            $symlistfile = $symfh->filename;
            print $symfh qq($_\n) for ( @sympacklist );
            $symfh->close;
        }
        
        my $results = {};
        {
            my $sourcepath = qq($targetdir/package);
            
            ExtUtils::Install::install(
                [
                    from_to             => { $sourcepath => $topath,
                                             write       => $packlistfile,
                                             read        => $symlistfile,
                                             },
                    verbose             => 1,
                    dry_run             => 0,
                    uninstall_shadows   => 0,
                    skip                => [ $self->get_info_filename ],
                    always_copy         => 1,
                    result              => $results,
                ]
            );
        }
        
        unlink($symlistfile) if $symlistfile;
        
    }
    
    if(defined($ExtUtils::Install::MUST_REBOOT)
         && $ExtUtils::Install::MUST_REBOOT ) {
        CP::LogWarning(t('Installation of Citrus Package "%s" requires that you reboot the system.', $self->packname));
    }
    
    $ExtUtils::Install::MUST_REBOOT = undef;
    
    CP::PurgeDirectory($targetdir);

    my $returndir = getcwd();
    for my $symlink ( @symlinks ) {
        chdir( $symlink->[0]);
        chmod( 0777, $symlink->[2]);
        unlink($symlink->[2]);
    }
    for my $symlink ( @symlinks ) {
        chdir( $symlink->[0]);
        symlink( $symlink->[1], $symlink->[2] );
    }
    chdir($returndir);
    
    #--------------------------------------------
    # Clean up for a non-removable package
    #--------------------------------------------
    if( !$self->can_remove && $self->remove_obsolete && -f $packlistfile ) {
        open my $fh, '<', $packlistfile or die qq(Could not open $packlistfile);
        while(<$fh>) {
            chomp;
            my $fname = $_;
            next if !-e $fname;
            $fname =~ s/\\/\//g;
            $fname = lc($fname) if CP::IsWindows();
            delete $obsolete{$fname};
        }
        close($fh);
        
        foreach my $filename( sort keys(%obsolete) ) {
            chmod(0644, $filename);
            unlink( $filename );
            CP::LogWarning(t('Obsolete file %s deleted during install', $filename));
        }
    }
    
    #--------------------------------------------
    # Update DB
    #--------------------------------------------
    
    $self->update_package_database_version( $packagedata->{version} );
}

sub update_package_database_version {
    my ($self, $version) = @_;
    try {
        require Citrus::Utils::PerlDB;
        my $db = Citrus::Utils::PerlDB->new;
        $db->update_installed_package_version( $self->packagebase, $version );
    } catch {
        # suppress warnings during build before we have installed DBI
        unless( $_ =~ /locate DBI/) {
            CP::LogWarning(t('Failed to update package database: %s', $_));
        }
    };
}

sub uninstall_package {
    my $self = shift;
    return 0 unless $self->can_remove;
    $self->remove_package;
}

sub remove_package {
    my $self = shift;
    my $packlist = $self->get_packlist_filepath();
    
    # fixup packlist
    {
	my @packlines = File::Slurp::read_file( $packlist );
	my $output = '';
	for my $line( @packlines ) {
	    chomp( $line );
	    if( -e $line ) {
		$output .= $line . qq(\n);
	    }
	}
	File::Slurp::write_file($packlist, $output);
	
    }
    
    # scope local %ENV
    {
        
        my @deletenv = qw(
            EU_INSTALL_SITE_SKIPFILE
            PERL_INSTALL_ROOT
            EU_INSTALL_IGNORE_SKIP
            EU_INSTALL_ALWAYS_COPY
            EU_ALWAYS_COPY
        );
        
        delete local @ENV{ @deletenv };

        $ExtUtils::Install::MUST_REBOOT = undef;
        ExtUtils::Install::uninstall( $packlist );
    }
    
    if(defined($ExtUtils::Install::MUST_REBOOT)
         && $ExtUtils::Install::MUST_REBOOT ) {
        CP::LogWarning(t('Removal of Citrus Package %s requires that you reboot the system.'), $self->packagebase );
    }
    
    $ExtUtils::Install::MUST_REBOOT = undef;
    
    $self->update_package_database_version( 0 );
    
    chmod( 0775, $packlist);
    unlink($packlist);
}

sub build_package_content {
    my ($self, $builder) = @_;
    
    #-----------------------------------
    # Clean and Create Package Directory
    #-----------------------------------
    
    my $targettop = Citrus::RootPath() . '/package';
    unless( $self->running_test ) {
        CP::PurgeDirectory($targettop) if -d $targettop;
        mkdir($targettop, 0755) if !-d $targettop;
        mkdir(qq($targettop/lib), 0755);
        mkdir(qq($targettop/bin), 0755);
    }
    
    #-----------------------------------
    # Build The Content
    #-----------------------------------
    
    {
        local $ENV{PERL5LIB} = qq($targettop/lib);
        for my $module ( $self->get_modulelist ) {
            $builder->build_package_module( $module, $self->wxwidgets );
        }
    }
}

sub get_object_for_packagebase {
    my ($self, $pbase) = @_;
    my $vpackclass = 'Citrus::VendorPack::' . $pbase;
    $vpackclass->require;
    return $vpackclass->new;
}

sub get_installed_conflicts {
    my $self = shift;
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    my $conflicts = $db->get_installed_packages_from_list(\@{ $self->conflicts });
    my @rlist = ();
    
    for my $cf ( @$conflicts ) {
        my $vpack = $self->get_object_for_packagebase($cf->{name});
        push( @rlist, { packbase => $cf->{name},
                        packname => $vpack->packname,
                        version  => $cf->{version} } );
    }
    
    return \@rlist;
}

sub get_required_modules {
    my $self = shift;
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    my $requires = $db->get_required_packages_from_list(\@{ $self->requires });
    my @rlist = ();
    
    for my $cf ( @$requires ) {
        my $vpack = $self->get_object_for_packagebase($cf->{name});
        push( @rlist, { packbase => $cf->{name},
                        packname => $vpack->packname,
                        version  => $cf->{version} } );
    }
    
    return \@rlist;
}


1;
