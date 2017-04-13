#########################################################################################
# Package       Citrus::VendorPack::Network
# Description:  Updates to Crypto Modules
# Created       Tue Oct 02 20:48:08 2012
# SVN Id        $Id: Network.pm 150 2012-10-12 03:42:39Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::VendorPack::Network;

#########################################################################################

use strict;
use warnings;
use Citrus::VendorPack::Base;
use base qw( Citrus::VendorPack::Base );
use CP;
sub new {
    my $class = shift;
   
    my @modulelist = qw(
        Test::Deep
        Digest::HMAC
        Digest::SHA1
        common::sense
        IO::Stringy
        YAML::Tiny
        Date::Format
        Authen::SASL
        LWP::Online
        Data::UUID
        Socket6
        IO::Socket::INET6
        XML::Stream
        Net::Daemon
        RPC::PlServer
        Mail::Internet
        MIME::Tools
        Email::Date::Format
        MIME::Types
        MIME::Base64
        MIME::QuotedPrint
        MIME::Lite
        IO::Scalar
        MIME::Parser
        Net::XMPP
        Net::Jabber
        SOAP::Lite
        SOAP::Transport::FTP
        SOAP::Transport::JABBER
        SOAP::Transport::TCP
        IO::Multiplex
        JSON::XS
    );
    
    my $self = $class->SUPER::new(
        {
          modulelist  => \@modulelist,
          packname    => 'Network Package',
          description => "Network communication module collection.",
          can_remove  => 0,
        }
    );
    return $self;
}

1;
