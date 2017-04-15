#########################################################################################
# Package       CP::Wx::Grid::Table
# Description:  Grid Table
# Created       Fri Mar 30 05:56:16 2012
# SVN Id        $Id: Table.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Wx::Grid::Table;

#########################################################################################

use CP::Perl;
use Wx;
use Wx::Grid;
use base qw( Wx::PlGridTable CP::Class );

our @properties = qw( tabledata );

__PACKAGE__->create_both_accessors( @properties );


sub new {
    my ( $class, $data ) = @_;
    my $self = $class->SUPER::new();
    $self->set_tabledata( $data );
    return $self;
}

sub GetNumberRows {
    my $self = shift;
    my $rowcount = scalar( @{ $self->get_tabledata->{datarows} } );
    return $rowcount;
}

sub GetNumberCols {
    my $self = shift;
    my $colcount = scalar( @{ $self->get_tabledata->{datacols} } );
    return $colcount;
}

sub IsEmptyCell {
    my($self, $row, $col) = @_;
    return (defined( $self->get_tabledata->{datarows}->[$row]->[$col] ) ) ? 0 : 1;
}

sub GetValue {
    my($self, $row, $col) = @_;
    return $self->get_tabledata->{datarows}->[$row]->[$col];
}

sub SetValue {
    my($self, $row, $col, $value) = @_;
    $self->get_tabledata->{datarows}->[$row]->[$col] = $value;
}

sub GetTypeName {
    my($self, $row, $col) = @_;
    return $self->get_tabledata->{datacols}->[$col]->{type};
}

sub CanGetValueAs {
    my($self, $row, $col) = @_;
    return $self->get_tabledata->{datacols}->[$col]->{type};
}

sub CanSetValueAs {
    my($self, $row, $col) = @_;
    return $self->get_tabledata->{datacols}->[$col]->{type};
}

sub GetValueAsLong { shift->GetValue( @_ ); }

sub GetValueAsDouble { shift->GetValue( @_ ); }

sub GetValueAsBool { shift->GetValue( @_ ); }

sub SetValueAsLong { shift->SetValue( @_ ); }

sub SetValueAsDouble { shift->SetValue( @_ ); }

sub SetValueAsBool { shift->SetValue( @_ ); }


1;
