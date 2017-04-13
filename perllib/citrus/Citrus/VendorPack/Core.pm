#########################################################################################
# Package       Citrus::VendorPack::Core
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Core;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;

sub new {
    my $class = shift;
        
    my @modulelist =  qw(
        UNIVERSAL::require
        Class::Accessor
        File::Copy::Recursive
        File::Slurp
        Try::Tiny
        URI
        Algorithm::Diff
        HTTP::Date
        File::Listing
        Encode::Locale
        Spiffy
        Test::Base
        Text::Diff
        Test::Differences
        Net::HTTP
        HTML::Tagset
        HTML::Parser
        LWP::MediaTypes
        IO::HTML
        HTTP::Message
        HTTP::Cookies
        HTTP::Daemon
        HTTP::Negotiate
        WWW::RobotRules
        LWP
        Module::Build
        Module::Pluggable
        Devel::CheckLib
    );
    
    my @windowslist = qw(
        Win32::WinError
        Win32::Registry
        Win32API::Registry
        Win32::TieRegistry
        Win32::ODBC
        Win32::OLE
        Bundle::libwin32
        Win32::Daemon
    );
    
    if( CP::IsWindows ) {
        unshift( @modulelist,  'Win32::API' ); # make it first
        push( @modulelist, @windowslist );
    }
    
    {
        unshift( @modulelist,  'Math::Int64' ); # make it first
        unshift( @modulelist,  'Encode::compat' ); # make it first
    }
    
    push ( @modulelist, 'Mac::SystemDirectory' ) if CP::IsMac;
    
    push( @modulelist,  qw(
        XML::Parser
        ExtUtils::XSpp
    ) );
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Core Package',
          description => 'Additional modules essential for module installation and maintenance.',
          can_remove  => 0,
        }
    );
    return $self;
}

1;
