#########################################################################################
# Package       Citrus::VendorPack::Database
# Description:  Updates to Database Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Database.pm 150 2012-10-12 03:42:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Database;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Text::CSV_XS
        Unicode::String
        SQL::Statement
        DBI
        DBD::SQLite
        DBD::mysql
        DBD::Pg
        DBD::CSV
        DB_File
    );
    
    if( CP::IsWindows ) {
        push( @modulelist, qw( DBD::ODBC DBD::ADO ) );
    }
    
    my $self = $class->SUPER::new(
        { modulelist  => \@modulelist,
          packname    => 'Database Package',
          description => "DBI modules with Open Source drivers and DB_File",
          can_remove  => 0,
        }
    );
    return $self;
}

1;
