package Kasetsu::UseCase::Game::Command::Idle;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    $self->player->idle_turns( $self->player->idle_turns + 1 );
    $self->player_logger->log_with_month("何も実行しませんでした。");
  };
}

__PACKAGE__->meta->make_immutable;

1;
