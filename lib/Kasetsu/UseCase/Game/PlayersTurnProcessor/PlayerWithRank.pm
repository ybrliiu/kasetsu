package Kasetsu::UseCase::Game::PlayersTurnProcessor::PlayerWithRank;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

has dto => (
  is => 'ro',
  isa => InstanceOf[PlayerDTO],
  handles => [qw( rank_points )],
  required => 1,
);

with 'Kasetsu::UseCase::Core::Player::WithRankRole';

install_method calc_max_salary => [], Int, sub ($self) {
  1000 + $self->rank_num() * 150;
};

__PACKAGE__->meta->make_immutable;

1;
