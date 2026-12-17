package Kasetsu::UseCase::Game::Command::ImproveAbility;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

sub improve_ability_id($self) { $self->player_command->extra_3 }

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;

    if ($self->improve_ability_id == 1) {
      $player->abilities->force->add_exp(2);
    }
    elsif ($self->improve_ability_id == 2) {
      $player->abilities->intellect->add_exp(2);
    }
    else {
      $player->abilities->leadership->add_exp(2);
    }

    my $ability_name_ja = +{
      1 => '武力',
      2 => '知力',
      3 => '統率力',
    }->{ $self->improve_ability_id };
    $self->player_logger->log_with_month($ability_name_ja . 'を強化しました。');
  };
}

__PACKAGE__->meta->make_immutable;

1;
