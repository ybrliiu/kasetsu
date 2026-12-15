package Kasetsu::UseCase::Game::PlayersUpdater::PlayerWithRank;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

has player => (
  is => 'ro',
  isa => InstanceOf[PlayerDTO],
  handles => [qw( rank_points )],
  required => 1,
);

with 'Kasetsu::UseCase::Core::Player::Rank';

__PACKAGE__->meta->make_immutable;

1;
