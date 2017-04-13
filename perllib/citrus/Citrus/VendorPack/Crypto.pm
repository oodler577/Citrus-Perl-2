#########################################################################################
# Package       Citrus::VendorPack::Crypto
# Description:  Updates to Crypto Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Crypto.pm 157 2012-10-12 08:15:41Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Crypto;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
    
    my @modulelist = qw(
        Test::Manifest
        Mozilla::CA
        Net::SSLeay
        IO::Socket::SSL
        LWP::Protocol::https
        Crypt::CBC
        Crypt::Blowfish
        Crypt::Rijndael
    );
    
    my $self = $class->SUPER::new(
        {
          modulelist  => \@modulelist,
          packname    => 'Crypto Package',
          description => "Modules useful for secure communications.",
          can_remove  => 0,
        }
    );
    return $self;
}

1;
