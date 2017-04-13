#########################################################################################
# Package       CM::Build::Modules
# Description:  Package Description
# Created       Mon Aug 01 12:56:46 2011
# SVN Id        $Id: Modules.pm 197 2013-05-19 06:46:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CM::Build::Modules;

#########################################################################################

use strict;
use warnings;
use CP::Class;
use base qw( CP::Class );
use CP;
use feature qw( switch );
use UNIVERSAL::require;
use CM;

__PACKAGE__->create_accessors( qw(
    vendorconfig siteconfig privconfig modules trunkroot
    vendorprefix siteprefix privprefix wxwidgets perlroot
    packprefix packconfig libroot citrusos architecture
    mingwroot flavour
));

sub new {
    my ($class, %params) = @_;
    
    my $self = $class->SUPER::new(\%params);
    
    my $libroot = join( '/', ( $self->trunkroot, 'libs',
                               $self->citrusos,
                               $self->architecture ) );
    
    $self->libroot($libroot);
    
    my $perlinstallroot = $self->perlroot;
    
    $self->vendorprefix( qq($perlinstallroot/vendor) );
    $self->siteprefix( qq($perlinstallroot/site) );
    $self->privprefix( $perlinstallroot );
    $self->packprefix( qq($perlinstallroot/package) );

    $self->_set_modulelist;
    
    return $self;
}

sub _set_modulelist {
    my $self = shift;
    
    my $libroot = $self->libroot;
    
    my $modules = {
        'Default::Install::Module' => {
            method => 'cpan',
            config => 'vendor',
            force  => 0,
            env    => {},
            handler => '',
        },
        
        'Crypt::SSLeay' => {
            method => (CP::IsMac()) ? 'cpan' : 'mhandler',
            config => 'vendor',
            force  => 0,
            env    => { 'PERL_MM_USE_DEFAULT' => 1 },
            handler => 'CM::Build::Module::Crypt_SSLeay',
        },
        
        'DBD::ODBC' => {
            method => 'cpan',
            config => 'vendor',
            force  => 0,
            env    => { 'PERL_MM_USE_DEFAULT' => 1 },
            handler => '',
        },
        
        'DB_File' => {
            method => 'cpan',
            config => 'vendor',
            force  => 0,
            env    => { 'DB_FILE_INCLUDE' => qq($libroot/include),  'DB_FILE_LIB' => qq($libroot/lib), },
            handler => '',
        },
        
        'MIME::Lite' => {
            method => 'cpan',
            config => 'vendor',
            force  => 0,
            env    => { 'PERL_MM_USE_DEFAULT' => 1 },
            handler => '',
        },
        
        'IO::Socket::SSL' => {
            method => 'cpan',
            config => 'vendor',
            force  => 1,
            env    => { 'SKIP_RNG_TEST' => 1 },
            handler => '',
        },
        
        'SOAP::Lite' => {
            method => 'mhandler',
            config => 'vendor',
            force  => 0,
            env    => { 'PERL_MM_USE_DEFAULT' => 1 },
            handler => 'CM::Build::Module::SOAP_Lite',
        },
        
        'Test::Harness' => {
            method => 'cpan',
            config => 'vendor',
            force  => 0,
            env    => { 'PERL5OPT' => '-MCitrus' },
            handler => '',
        },
    };
    
    my @privcpan = qw(
        ExtUtils::CBuilder
        ExtUtils::MY_Metafile
        ExtUtils::ParseXS
        ExtUtils::XSpp
        Storable
        Thread::Queue
        threads
        threads::shared
    );
    
    for my $modulename ( @privcpan ) {
        $modules->{$modulename} = {
            method => 'cpan',
            config => 'priv',
            force  => 0,
            env    => {},
            handler => '',
        };
    }
    # Win32::API
    
    # MailTools
    my @standardmhandlers = qw(
        Crypt::Blowfish
        DBI
        Data::UUID
        DBD::Pg
        DBD::mysql
        DBD::SQLite
        ExtUtils::FakeConfig
        GD
        IPC::Run
        Mac::SystemDirectory
        Net::Daemon
        Net::SSLeay
        Net::XMPP
        Net::Jabber
        OpenGL
        Tk
        Tk::CursorControl
        Tk::MListbox
        Tk::ObjEditor
        Tk::SMListbox
        Win32::API
        Win32::ODBC
        Win32::Registry
        Win32::TieRegistry
        Win32API::Registry
        XML::Parser
        XML::Stream
    );
    
    for my $modulename ( @standardmhandlers ) {
        my $handlerbase = $modulename;
        $handlerbase =~ s/::/_/g;
        $modules->{$modulename} = {
            method => 'mhandler',
            config => 'vendor',
            force  => 0,
            env    => {},
            handler => 'CM::Build::Module::' . $handlerbase,
        };
    }
    
    my @wxstandardmhandlers = qw(
        Alien::wxWidgets
        Wx
        Wx::ActiveX
        Wx::Demo
        Wx::GLCanvas
        Wx::Scintilla
        Wx::TreeListCtrl
        Wx::Perl::ProcessStream
        Wx::PdfDocument
    );
    
    for my $modulename ( @wxstandardmhandlers ) {
        my $handlerbase = $modulename;
        $handlerbase =~ s/::/_/g;
        $modules->{$modulename} = {
            method => 'mhandler',
            config => 'vendor',
            force  => 0,
            env    => {},
            handler => 'CM::Build::Module::' . $handlerbase,
        };
    }
    
    # module build always coughs on our long pathnames
    my @forcecpan = qw(
        Text::English
        Win32::Clipboard
        Win32::TieRegistry
        Win32::OLE
        Module::Build
        IO::Stringy
        IO::Multiplex
    );
    
    for my $modulename ( @forcecpan ) {
        $modules->{$modulename} = {
            method => 'cpan',
            config => 'vendor',
            force  => 1,
            env    => {},
            handler => '',
        };
    }
    
    # pure perl
    my @wxforcecpan = qw(
        Wx::Perl::FSHandler::LWP
        Wx::Perl::ListView
        Wx::Perl::ListCtrl
        Wx::Perl::TreeView
    );
    
    for my $modulename ( @wxforcecpan ) {
        $modules->{$modulename} = {
            method => 'cpan',
            config => 'vendor',
            force  => 1,
            env    => {},
            handler => '',
        };
    }
    
    $self->modules($modules);
}

sub install_package {
    my( $self, $package ) = @_;
    my $packageclass = 'Citrus::VendorPack::' . $package;
    $packageclass->require or die qq( Could not load $packageclass );
    $self->install_module( $_ ) for ( @{ $packageclass->new->get_modulelist } );
}

sub install_module {
    my($self, $modulename) = @_;
    
    my $module = $self->modules->{'Default::Install::Module'};
    
    if(exists( $self->modules->{$modulename} ) ) {
        $module = $self->modules->{$modulename};
    }
        
    my %buildmodule = %$module;
    
    $buildmodule{module} = $modulename;
    
    my $homedir = $self->trunkroot . '/scripts';
    
    {
        chdir($homedir);
        
        given ( $buildmodule{method} ) {
            when( 'cpan') {
                $self->install_cpan( \%buildmodule );
            }
            when( 'mhandler' ) {
                $self->install_mhandler( \%buildmodule );
            }
            default {
                die qq(Installation method $_ not supported);
            }
        }
    }
    
}

sub install_cpan {
    my($self, $mod) = @_;
    my $command = 'cpan ';
    
    # note that the config is overridden by vendor pack
    
    if( $mod->{config} eq 'vendor' ) {
        $command .= '-j ' . $self->vendorconfig . ' ';
    } elsif( $mod->{config} eq 'priv' ) {
        $command .= '-j ' . $self->privconfig . ' ';
    } elsif( $mod->{config} eq 'site' ) {
        $command .= '-j ' . $self->siteconfig . ' ';
    } elsif( $mod->{config} eq 'package' ) {
        $command .= '-j ' . $self->packconfig . ' ';
    } else {
        die qq(Unknown cpan config '$mod->{config}' for module '$mod->{module}');
    }
    
    if( $mod->{force} ) {
        $command .= '-fi ';
    } else {
        $command .= '-i ';
    }
    
    $command .= $mod->{module};
    
    {
        my %restorenv = ();
        for my $key ( sort keys( %{ $mod->{env} } ) ) {
            $restorenv{$key} = exists( $ENV{$key} ) ? $ENV{$key} : undef;
            $ENV{$key} = $mod->{env}->{$key};
        }
        
        print qq(\n---------------------------------------------------------\nCITRUS CPAN COMMAND $command\n---------------------------------------------------------\n);
        
        system($command) and die qq(Command $command failed.);
        
        foreach my $key ( sort keys( %restorenv ) ) {
            if(defined($restorenv{$key})) {
                $ENV{$key} = $restorenv{$key};
            } else {
                delete( $ENV{$key} );
            }
        }
        
    }
}

sub install_mhandler {
    my($self, $mod) = @_;
    
    my $installprefix;
    my $wxwidgets = $self->wxwidgets;
    
    if( $mod->{config} eq 'vendor' ) {
        $installprefix = $self->vendorprefix;
    } elsif( $mod->{config} eq 'priv' ) {
        $installprefix = $self->privprefix;
    } elsif( $mod->{config} eq 'site' ) {
        $installprefix = $self->siteprefix;
    } elsif( $mod->{config} eq 'package' ) {
        $installprefix = $self->packprefix;
    } else {
        die qq(Unknown mhandler config '$mod->{config}' for module '$mod->{module}');
    }
    
    my $handlerclass = $mod->{handler};
    eval "require $handlerclass;";
    my $errors = $@;
    
    if(!$errors) {
        print qq(\n---------------------------------------------------------\nCITRUS HANDLER INSTALL $mod->{module}\n---------------------------------------------------------\n);
        
        
        my %restorenv = ();
        for my $key ( sort keys( %{ $mod->{env} } ) ) {
            $restorenv{$key} = exists( $ENV{$key} ) ? $ENV{$key} : undef;
            $ENV{$key} = $mod->{env}->{$key};
        }
        
        my $handler = $handlerclass->new(
            trunkroot     => $self->trunkroot,
            installprefix => $installprefix,
            wxwidgets     => $wxwidgets,
            perlroot      => $self->perlroot,
            libroot       => $self->libroot,
            citrusos      => $self->citrusos,
            architecture  => $self->architecture,
            mingwroot     => $self->mingwroot,
            flavour       => $self->flavour,
            
            );
        $self->install_module( $_ ) for ( $handler->get_prereq  );
        $handler->build;
        
        foreach my $key ( sort keys( %restorenv ) ) {
            if(defined($restorenv{$key})) {
                $ENV{$key} = $restorenv{$key};
            } else {
                delete( $ENV{$key} );
            }
        }
        
    } else {
        die qq(Could not load handler class $handlerclass : $errors);
    }
}

1;
