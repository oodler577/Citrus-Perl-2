#########################################################################################
# Package       Citrus::VendorPack::Vendor
# Description:  Updates to Vendor Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Vendor.pm 150 2012-10-12 03:42:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Vendor;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;

sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Archive::Zip
        Sub::Uplevel
        Test::Exception
        Carp::Clan
        Bit::Vector
        Clone
        Params::Util
        Sub::Install
        Data::OptList
        File::Remove
        Hook::LexWrap
        List::MoreUtils
        Parse::Binary
        Sub::Exporter
        Test::Tester
        Test::NoWarnings
        Test::Object
        Test::Output
        Test::SubCalls
        Locale::Msgfmt
        Getopt::ArgvFile
        Text::Patch
        File::chdir
        IPC::Run
        YAML
        Date::Calc
        CGI
        HTML::Template
        Module::Info
        Class::Inspector
        Task::Weaken
        XML::NamespaceSupport
        XML::SAX::Base
        XML::SAX
        XML::SAX::Expat
        XML::Simple
        Win32::Exe
        PAR::Dist
        PAR
        Module::ScanDeps
        IO::String
        PPI
        Module::Extract::Use
        PerlIO::gzip
        DateTime
        DateTime::TimeZone
        DateTime::Format::Pg
        DateTime::Format::MySQL
        DateTime::Format::ISO8601
        DateTime::Format::XSD 
    );
    
    push (@modulelist, 'OpenGL') unless( CP::IsLinux() ); #if Citrus::Flavour() ne 'el3';

    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Vendor Standard Package',
          description => "Modules installed as standard in the vendor's distributions",
          can_remove  => 0,
        }
    );
    
    return $self;
}

1;
