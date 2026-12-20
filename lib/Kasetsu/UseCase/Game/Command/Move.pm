package Kasetsu::UseCase::Game::Command::Move;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::PlayerWithCountry';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::TownAdjacency';
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';

use List::Util qw( max );

has countries => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[CountryDTO] ],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('countries')->fetch_all_rows() },
);

has towns_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('towns') },
);

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($current_town, $player) = ($self->player->town, $self->player);

    my $town_index_to_move = $self->player_command->extra_3;
    my $town_to_move = $self->towns_file->fetch_row_by_index($town_index_to_move);
    if ( TownAdjacency->are_adjacent($current_town, $town_to_move) ) {
      $player->town_index($town_to_move->index);
      my $player_with_country = PlayerWithCountry->new(
        player => $player,
        countries => $self->countries,
      );
      if ($player_with_country->has_country) {
        $player->contribution($player->contribution + 20);
      }
      $player->abilities->leadership->increment_exp();
      $self->player_logger->log_with_month("@{[ $town_to_move->name ]}へ移動しました。");
    }
    else {
      $self->player_logger->log_with_month("@{[ $town_to_move->name ]}へ移動できません。現在位置:@{[ $current_town->name ]}");
    }
  };
}

__PACKAGE__->meta->make_immutable;

1;
