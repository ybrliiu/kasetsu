package Kasetsu::UseCase::Game::CommandExecutor::PlayerWithCountry;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Core::Player::WithCountryRole';

use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player';

BEGIN {
  has player => (
    is       => 'ro',
    isa      => InstanceOf[Player],
    handles  => ['country_id'],
    required => 1,
  );
}

__PACKAGE__->meta->make_immutable;

1;
