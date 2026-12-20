package Kasetsu::UseCase::Game::Command::DefendTown;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use constant TownDefenderDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::TownDefender';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::TownDefenders';

with 'Kasetsu::UseCase::Game::Command::Role';

has town_defenders_file => (
  is      => 'ro',
  isa     => InstanceOf [MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('town_defenders') },
);

has town_defenders => (
  is      => 'rw',
  isa     => ArrayRef[ InstanceOf[TownDefenderDTO] ],
  lazy    => 1,
  builder => sub ($self) { $self->town_defenders_file->fetch_all_rows() },
);

install_method on_try_execute => [], Maybe[Str], sub ($self) {
  if ( $self->player->soldier_count == 0 ) {
    return '兵0では守備につけません。';
  }
  else {
    return undef;
  }
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    $self->town_defenders( TownDefenders->add_to_front($self->town_defenders, $player->dto) );
    $player->contribution($player->contribution + 25);
    $player->abilities->leadership->increment_exp();
    $self->player_logger->log_with_month($player->town->name . 'の守備につきました。');
  };
}

install_method store => [], Any, sub ($self) {
  $self->town_defenders_file->store_all_rows($self->town_defenders);
};

__PACKAGE__->meta->make_immutable;

1;
