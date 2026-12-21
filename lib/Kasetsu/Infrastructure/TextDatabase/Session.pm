package Kasetsu::Infrastructure::TextDatabase::Session;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::Database';
use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use aliased 'Kasetsu::Infrastructure::TextDatabase::LogFile';
use aliased 'Kasetsu::Infrastructure::TextDatabase::CommandFile';

use Carp qw( croak );
use Hash::Util qw( lock_ref_keys );

use constant StateWrite => Dict[
  file          => InstanceOf[ SingleRowFile, MultipleRowsFile ],
  rows_of_index => Maybe[ Map[ Int, Object ] ],
  row           => Maybe[Object],
  all_rows      => Maybe[ ArrayRef[Object] ],
];

has _db => (
  is      => 'ro',
  isa     => InstanceOf[Database],
  default => sub { TextDatabase->database },
);

has _state_writes => (
  is      => 'ro',
  isa     => Map[Str, StateWrite],
  default => sub { +{} },
);

has _log_writers => (
  is      => 'ro',
  isa     => Map[Str, ArrayRef[Object]],
  default => sub { +{} },
);

has _loaded => (
  is      => 'ro',
  isa     => HashRef,
  default => sub { +{} },
);

install_method _state_write_of => Str, StateWrite, sub ($self, $collection_name) {
  $self->_state_writes->{$collection_name} //= lock_ref_keys({
    file          => $self->_db->get_collection($collection_name),
    rows_of_index => undef,
    row           => undef,
    rows          => undef,
  });
};

install_sub _same_or_die => [ Str, Maybe[Object], Object ], Any, sub ($key, $registered, $row) {
  if ( defined $registered && $registered != $row ) {
    croak $key . ' に登録済みのデータと異なるデータが登録されました。';
  }
};

install_method store_row => [ Str, Object ], Any, sub ($self, $collection_name, $row) {
  my $state_write = $self->_state_write_of($collection_name);
  unless ( $row isa $state_write->{file}->record->dto_class ) {
    croak "row class(@{[ ref $row ]}) が collection: ${collection_name} の dto class と一致しません。";
  }

  if ( $state_write->{file}->isa(MultipleRowsFile) ) {
    die "${collection_name} は全置換と行単位の更新が混在しています" if defined $state_write->{all_rows};
    _same_or_die($collection_name, $state_write->{rows_of_index}{ $row->index }, $row);
    $state_write->{rows_of_index}{ $row->index } = $row;
  }
  elsif ( $state_write->{file}->isa(SingleRowFile) ) {
    _same_or_die($collection_name, $state_write->{row}{ $row->index }, $row);
    $state_write->{row} = $row;
  }
  else {
    croak '利用できないファイルタイプです。';
  }
};

install_method store_all_rows => [ Str, ArrayRef[Object] ], Any, sub ($self, $collection_name, $rows) {
  my $state_write = $self->_state_write_of($collection_name);
  # 型のチェックは Type::Tiny にやらせる
  unless ( $rows->[0]->isa($state_write->{file}->record->dto_class) ) {
    croak "row class(@{[ ref $rows->[0] ]}) が collection: ${collection_name} の dto class と一致しません。";
  }

  if ( $state_write->{file}->isa(MultipleRowsFile) || $state_write->{file}->isa(CommandFile) ) {
    die "${collection_name} は全置換と行単位の更新が混在しています" if defined $state_write->{rows_of_index};
    _same_or_die($state_write->{all_rows}, $rows);
    $state_write->{all_rows} = $rows;
  }
  else {
    croak '利用できないファイルタイプです。';
  }

};

install_method append_row => [Str, Object], Any, sub ($self, $collection_name, $row) {
};

__PACKAGE__->meta->make_immutable;

1;

__END__

PlayerLoggerはどうする?いちいちSessionに生やしたくないが
-> Sessionを継承した PlayerTurnSession を作ってそこに PlayerLogger を生やすのはどうか

