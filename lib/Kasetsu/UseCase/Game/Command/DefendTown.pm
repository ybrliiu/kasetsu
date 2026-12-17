package Kasetsu::UseCase::Game::Command::DefendTown;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use constant TownDefenderDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::TownDefender';

with 'Kasetsu::UseCase::Game::Command::Role';

has town_defenders_file => (
  is      => 'ro',
  isa     => InstanceOf [MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('town_defenders') },
);

has town_defenders => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[TownDefenderDTO] ],
  lazy    => 1,
  builder => sub ($self) { $self->town_defenders_file->fetch_all_rows() },
);

has updated_town_defenders => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[TownDefenderDTO] ],
  lazy    => 1,
  builder => '_build_updated_town_defenders',
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  if ( $self->player->soldier_count == 0 ) {
    return '兵0では守備につけません。';
  }
  else {
    return undef;
  }
};

install_method _build_updated_town_defenders => [], ArrayRef[ InstanceOf[TownDefenderDTO] ], sub ($self) {
  my $player = $self->player;
  my @updated_town_defenders = (
    TownDefenderDTO->new(
      player_id         => $player->id,
      player_name       => $player->name,
      town_index        => $player->town_index,
      _unknown          => 0,
      player_country_id => $player->country_id,
    ),
    ( grep { $_->player_id ne $player->id } $self->town_defenders->@* ),
  );
  return \@updated_town_defenders;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    $player->contribution($player->contribution + 25);
    $player->abilities->leadership->increment_exp();
    $self->player_logger->log_with_month($player->town->name . 'の守備につきました。');
  };
}

install_method store => [], Any, sub ($self) {
  $self->town_defenders_file->store_all_rows($self->updated_town_defenders);
};

__PACKAGE__->meta->make_immutable;

1;
