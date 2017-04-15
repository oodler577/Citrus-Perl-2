#########################################################################################
# Package       CP::Database
# Description:  CP Manage Data
# Created       Mon Apr 02 12:36:24 2012
# SVN Id        $Id: Database.pm 7 2012-10-12 05:22:30Z Mark Dootson $
# Copyright:    Copyright (c) 2012 Mark Dootson
# Licence:      This program is free software; you can redistribute it 
#               and/or modify it under the same terms as Perl itself
#########################################################################################

package CP::Database;

#########################################################################################

use CP::Perl;
use CP::Class;
use base qw( CP::Class );
use DBI;
use CP::Language;
use CP::Constant qw( :database );

__PACKAGE__->create_both_accessors( qw( dbhandle driver database host port username password attributes write_required dbtype hasdisconnected) );

#-----------------------------------------------------------------------------
# Connection and Setup
#-----------------------------------------------------------------------------

sub new {
    my ($class, $params) = @_;
    if($params->{attributes}) {
        $params->{attributes}->{sqlite_use_immediate_transaction} = 1;
        $params->{attributes}->{sqlite_unicode} = 1;
    } else {
        $params->{attributes} = { PrintError => 1,
                                  RaiseError => 1,
                                  sqlite_use_immediate_transaction => 1,
                                  HandleError => \&error_handler,
                                  sqlite_unicode => 1,
                                  };
    }
    $params->{driver} ||= 'SQLite';
    $params->{host} ||= undef;
    $params->{database} ||= undef;
    $params->{port} ||= undef;
    $params->{username} ||= '';
    $params->{password} ||= '';
    $params->{shadowfile} ||= '';
    $params->{write_required} = 0;
    $params->{dbtype} ||= CP_DB_TYPE_STANDARD;
    $params->{hasdisconnected} = 0;
    my $self = $class->SUPER::new($params);
    CP::LogDebug('Database Opened At %s', $params->{database});
    return $self;
}

sub error_handler {
    return 0 if $CP::_DEBUG;
    my @mlines = split(/\n/, $_[0]);
    my $message = '';
    for my $line ( @mlines ) {
        $line =~ s/^DBD::SQLite//i;
        $line =~ s/^::[A-Za-z0-9]+//;
        $message .= qq(\n) if $message;
        $message = 'database error: ' . $line;
    }
    $_[0] = $message;
    return 0;
}

sub dbh {
    my $self = shift;
    my $handle = $self->get_dbhandle;
    return $handle if $handle;
    my $dbh = $self->connectdb;
    $self->set_dbhandle($dbh);
    $dbh->sqlite_commit_hook(
        ( $self->get_dbtype != CP_DB_TYPE_STANDARD )
            ? sub {
                    $self->set_write_required(1);
                    return 0;
                    }
            : sub { 0 }
        );
    $self->load_memory if(( $self->get_dbtype != CP_DB_TYPE_STANDARD ) && ( -f $self->get_database ));
    $self->set_write_required(0);
    return $self->get_dbhandle;
}

sub connectdb {
    my $self = shift;
    my $dsn = $self->get_dsn;
    my $attribs = $self->get_attributes;
    CP::LogDebug('Connecting to database dsn %s', $dsn);
    my $dbh = DBI->connect($dsn, $self->get_username, $self->get_password, $self->get_attributes);
}

sub disconnectdb {
    my $self = shift;
    return if $self->get_hasdisconnected;
    $self->set_hasdisconnected(1);
    my $dbh = $self->get_dbhandle;
    if($dbh && $dbh->ping) {
        if(($self->get_dbtype == CP_DB_TYPE_AUTO_MEMORY) && ($self->get_write_required)) {
            $self->dump_memory;
        }
        $dbh->disconnect;
        $self->set_dbhandle(undef);
        undef $dbh;
    }
}

sub get_dsn {
    my $self = shift;
    my $dsn = 'dbi:' . $self->get_driver . ':';
    if(my $host = $self->get_host) {
        $dsn .= qq(host=$host;);
    }
    if(my $database = $self->get_database) {
        $dsn .= ( $self->get_dbtype == CP_DB_TYPE_STANDARD ) ? qq(dbname=$database;) : 'dbname=:memory:';
    }
    if(my $port = $self->get_port) {
        $dsn .= qq(port=$port;);
    }
    return $dsn;
}

#-----------------------------------------------------------------------------
# Transaction Control
#-----------------------------------------------------------------------------

sub begin_work {
    my $self = shift;
    $self->dbh->begin_work;
}

sub commit {
    my $self = shift;
    $self->dbh->commit;
}

sub rollback {
    my $self = shift;
    $self->dbh->rollback;
}

#-----------------------------------------------------------------------------
# DBI Aliases
#-----------------------------------------------------------------------------

sub do { shift->dbh->do(@_); }
sub prepare { shift->dbh->prepare(@_); }
sub execute { shift->dbh->execute(@_); }

#-----------------------------------------------------------------------------
# Standard DB Methods
#-----------------------------------------------------------------------------

sub db_select_arrayref {
    my ($self, $sql, @args) = @_;
    my $sth = $self->dbh->prepare($sql);
    $sth->execute(@args);
    my $table = $sth->fetchall_arrayref;
    $sth->finish if $sth->{Active};
    return $table;
}

sub db_selectrow_array {
    my ($self, $sql, @args) = @_;
    my $table = $self->db_select_arrayref($sql, @args);
    my @data = ( exists($table->[0]) ) ? @{ $table->[0] } : ();
    return @data;
}

sub db_execute {
    my ($self, $sql, @args) = @_;
    my $sth = $self->dbh->prepare($sql);
    my $result = $sth->execute(@args);
    my $numrows =  $sth->rows;
    $sth->finish if $sth->{Active};
    return $numrows;
}

sub load_memory {
    my ($self, $databasefile) = @_;
    return 1 if $self->get_dbtype == CP_DB_TYPE_STANDARD;
    $databasefile ||= $self->get_database;
    CP::LogDebug('Database loading to memory from file %s', $databasefile);
    $self->dbh->sqlite_backup_from_file($databasefile);
    $self->set_write_required(0);
    CP::LogDebug('Memory Database Loaded From %s', $self->get_database);
}

sub dump_memory {
    my ($self, $databasefile) = @_;
    return 1 if $self->get_dbtype == CP_DB_TYPE_STANDARD;
    $databasefile ||= $self->get_database;
    $self->dbh->sqlite_backup_to_file($databasefile);
    $self->set_write_required(0);
    CP::LogDebug('Memory Database Dumped To %s', $self->get_database);
}

sub is_dirty { $_[0]->get_write_required; }


1;
