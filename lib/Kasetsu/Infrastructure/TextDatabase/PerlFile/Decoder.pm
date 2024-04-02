package Kasetsu::Infrastructure::TextDatabase::PerlFile::Decoder;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase::Columns';
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );
use Kasetsu::Infrastructure::TextDatabase::Exporter qw( :column_classes_alias );
use Cwd qw( getcwd );
use Carp qw( croak );
use File::Basename qw( dirname );

has record => (
  is       => 'ro',
  isa      => RecordType,
  required => 1,
);

sub _load {
  state $c = compile(Str);
  my ($filename) = $c->(@_);

  my (undef, $file) = caller;

  my ($config, $errno) = do {
    local @INC = (getcwd(), dirname($file));
    (do $filename, $!);
  };

  croak $@ if $@;
  croak $! unless defined $config;
  unless (ref $config eq 'ARRAY') {
    croak "$filename does not return ArrayRef.";
  }

  $config;
}

sub decode {
  state $c = compile(Invocant, Str);
  my ($self, $filename) = $c->(@_);

  my $raw_rows = _load($filename);
  map { $self->record->dto_class->new($_) } @$raw_rows;
}

sub _decode_raw_row {
  my ($raw_row, $record, $maybe_extra) = (@_);

  my $columns = $record->columns;
  my @fields  = map { $raw_row->{ $_->name } } @$columns;

  my %params = map {
    my ($column, $field) = ($columns->[$_], $fields[$_]);

    # ここで発覚したこと
    # PerlFile には NestedColumn も JSONColumn もいらないんだよな
    # PerlFile 用の NestedColumn はあったほうが嬉しいけど separator がない PerlFile 用の NestedColumn になる
    # 対応案
    # PerlFile用 NestedColumn を作成
    # TextFileColumnType = InstanceOf[Column] | InstanceOf[TextFileNestedColumn] | InstanceOf[JSONColumn]
    # PerlFileColumnType = InstanceOf[Column] | InstanceOf[PerlFileNestedColumn]
    # Columns の型を作り、総称型を作れるようにする
    # ColumnsType[TextfileColumnType], ColumnsType[PerlFileColumnType]
    # RecordTypeの型パラメータを増やして ColumnsType を指定できるようにする
    # RecordType[DTO, ColumnsType]
    $column->name => do {
      if ( $column->isa(NestedColumn) ) {
        _decode_raw_row($field, quotemeta $column->separator, $column->record);
      }
      elsif ( $column->isa(JSONColumn) ) {
        $column->record->dto_class->new(decode_json $field);
      }
      else {
        $field;
      }
    };
  } 0 .. $#columns;

  $record->dto_class->new(%params, defined $maybe_extra ? @$maybe_extra : ());
}

__PACKAGE__->meta->make_immutable;

1;
