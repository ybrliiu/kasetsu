package Kasetsu::Controller::Web::Game::Index;
use Kasetsu::Base;
use aliased 'Kasetsu::UseCase::Game::MonthProcessor';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';

install_method root => [], HashRef, sub ($class) {
  return +{
  };
};

1;
