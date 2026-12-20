package Kasetsu::Controller::Web::Game::Index;
use Kasetsu::Base;
use aliased 'Kasetsu::UseCase::Game::Updater';
use aliased 'Kasetsu::UseCase::Game::PlayersUpdater';

install_method root => [], HashRef, sub ($class) {
  return +{
  };
};

1;
