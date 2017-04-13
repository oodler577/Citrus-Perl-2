#########################################################################################
# Package       Citrus::Utils::Data::Manage
# Description:  Citrus Manage Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: Manage.pm 149 2012-10-11 02:46:01Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package Citrus::Utils::Data::Manage;

#########################################################################################

use CP::Perl;
use CP::Wx::Validator;
use base qw( CP::Wx::Validator::Data );
use CP;
use CP::Language;
use Storable;

our @citrusitems = qw(
    citrusname
    citrusversion
    citrusperl
    citrusrelocated
    osxsdkpath
    signature
);

our @configitems = qw(
    mingwgccpath
    catalogdate
    catalogversion
);

our @handleditems = qw(
    packages
);


sub new {
    my ($class, $readonly) = @_;
    $readonly ||= 0; # unused
    my $self = $class->SUPER::new( @citrusitems, @configitems, @handleditems );
    return $self;
}

sub read_data {
    my $self = shift;
    CP::LogDebug('Reading Citrus Manage Panel Detail');
    # Always reload Citrus
    {
        no warnings;
        delete $INC{'Citrus.pm'} if exists($INC{'Citrus.pm'});
        require Citrus;
    }
    
    # ro Citrus Values
    $self->set_value('citrusname', Citrus::DistLongName());
    $self->set_value('citrusversion', Citrus::Version() );
    $self->set_value('citrusperl', Citrus::PerlVersion());
    $self->set_value('citrusrelocated', Citrus::Relocated());
    $self->set_value('signature', Citrus::Signature());
    $self->set_value('osxsdkpath', Citrus::OSXSDK());
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    
    # Config Items
    my $values = $db->get_config_values;
    for my $type( @configitems ) {
        $self->set_value($type, $values->{$type});
    }
    
    # handled Items
    $self->set_value('packages', $db->get_packages);
    return 1;
}

sub write_data {
    my $self = shift;
    CP::LogDebug('Writing Citrus Manage Panel Detail');
    
    my $db = CP::TheApp->get_perldb or croak(t('Could not open Perl Utils data.'));
    $db->begin_work;
    my $error;
    try {
        # Config Items
        for my $type( @configitems ) {
            $db->set_config_value($type, $self->get_value($type));
        }
        # Handled Items
        $db->set_packages( $self->get_value('packages') );
    } catch {
        $error = $_;
    };
    if($error) {
        $db->rollback;
        croak($error);
    } else {
        $db->commit;
    }
    
    return 1;
}

1;
