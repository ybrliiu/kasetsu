package Kasetsu::UseCase::Game::Command::TrainSoldiers;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );

use constant TRAINING_MAX => 100;

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
  
    my $increase_raw = int( $player->leadership / 6 + rand( $player->leadership / 6 ) );
    my $increase = min($player->soldier_training + $increase_raw, TRAINING_MAX) - $player->soldier_training;
    $player->soldier_training( $player->soldier_training + $increase );
  
    $player->contribution($player->contribution + 15);
    $player->abilities->leadership->increment_exp();
    $self->player_logger
      ->log_with_month("兵士の訓練度が<font color=red>@{[ $player->soldier_training ]}</font>になりました。");
  };
}

__PACKAGE__->meta->make_immutable;

1;
