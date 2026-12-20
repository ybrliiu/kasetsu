package Kasetsu::Controller::Web::Game::Index;
use Kasetsu::Base;
use aliased 'Kasetsu::UseCase::Game::Updater';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';

install_method root => [], HashRef, sub ($class) {
  return +{
  };
};

1;
