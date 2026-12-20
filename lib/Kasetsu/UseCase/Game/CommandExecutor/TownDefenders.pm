package Kasetsu::UseCase::Game::CommandExecutor::TownDefenders;
use Kasetsu::Base;

use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant TownDefenderDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::TownDefender';

install_method add_to_front => [
  ArrayRef[ InstanceOf[TownDefenderDTO] ], InstanceOf[PlayerDTO]
], ArrayRef[ InstanceOf[TownDefenderDTO] ], sub ($class, $town_defenders, $player) {
  my @updated_town_defenders = (
    TownDefenderDTO->new(
      player_id         => $player->id,
      player_name       => $player->name,
      town_index        => $player->town_index,
      _unknown          => 0,
      player_country_id => $player->country_id,
    ),
    ( grep { $_->player_id ne $player->id } $town_defenders->@* ),
  );
  return \@updated_town_defenders;
};

1;
