package Kasetsu::Infrastructure::PerlFileDatabase::File;
use Kasetsu::Base;
use Mouse;

use Type::Tiny;
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::NestedColumn';
use Kasetsu::Infrastructure::PerlFileDatabase::Record qw( RecordType );
use Encode qw( decode_utf8 );

my $IndexedDTOClassRecordType = do {
  my $IndexedDTOClassType = Type::Tiny->new(
    name       => 'IndexedDTOClassType',
    parent     => ClassName,
    constraint => sub {
      my $got = shift;
      $got->can('index');
    },
  );
  RecordType[$IndexedDTOClassType];
};

my $IndexedDTOType = Type::Tiny->new(
  name       => 'IndexedDTOType',
  parent     => Object,
  constraint => sub {
    my $got = shift;
    $got->can('index');
  },
);

has path => (
  is       => 'ro',
  isa      => Str,
  required => 1,
);

has record => (
  is       => 'ro',
  isa      => $IndexedDTOClassRecordType,
  required => 1,
);

has _dto_list => (
  is      => 'ro',
  isa     => ArrayRef[$IndexedDTOType],
  lazy    => 1,
  builder => 'mapping',
);

sub mapping {
  my $self = shift;
  my $data = $self->_load();
  [
    map { _data_to_dto($_->[1], $self->record, +{ index => $_->[0] }) }
    map { [ $_ => $data->[$_] ] } 0 .. $#$data
  ];
}

sub _load {
  my $self = shift;
  my $data = do $self->path;
  unless (defined $data) {
    die "couldn't compile @{[ $self->path ]}: $@" if $@;
    die "couldn't load @{[ $self->path ]}: $!" if $!;
    die "couldn't run @{[ $self->path ]}";
  }
  $data;
}

sub _data_to_dto {
  my ($data, $record, $maybe_extra) = @_;
  my %params_of_column_name = map {
    $_->name => do {
      if ( $_->isa(NestedColumn) ) {
        _data_to_dto($data->{ $_->name }, $_->record);
      }
      else {
        decode_utf8($data->{ $_->name });
      }
    };
  } $record->columns->@*;
  $record->dto_class->new(%params_of_column_name, %$maybe_extra);
}

sub get_row {
    state $c = compile(Invocant, Int);
    my ($self, $id) = $c->(@_);
    $self->_dto_list->[$id];
}

sub get_all_rows {
    my $self = shift;
    $self->_dto_list;
}

__PACKAGE__->meta->make_immutable;

1;
