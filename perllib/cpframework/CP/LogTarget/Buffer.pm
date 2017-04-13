#########################################################################################
# SVN FILE:     $URL: http://svn..net/svn/framework/trunk/perl/common/PD/LogTarget/Buffer.pm $
# Package       CP::LogTarget::Buffer
# Description:  Package Description
# Created       Thu Dec 08 07:45:13 2011
# svn id        $Id: Buffer.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2011 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::LogTarget::Buffer;

#########################################################################################

use CP::Perl;

require CP::LogTarget::Base;
use base qw( CP::LogTarget::Base );

our @properties = qw ( Buffers );

__PACKAGE__->create_both_accessors( @properties );

sub new {
    my ($class, $locallevel) = @_;
    my $self = $class->SUPER::new('Buffer');
    $self->SetBuffers([]);
    $self->SetLocalLevel($locallevel);
    return $self;
}

sub Log {
    my($self, $level, @params) = @_;
    push(@{ $self->GetBuffers }, [ $level, \@params ]);
}

sub FlushBuffers {
    my $self = shift;
    my $minlevel = 5;
    while (my $buffer = shift @{ $self->GetBuffers } ) {
        $minlevel = $buffer->[0] if $buffer->[0] < $minlevel;
        $_->Log( $buffer->[0],  $buffer->[1] ) for ( CP::EnumLogTargets() );
    }
    return $minlevel;
}


1;
