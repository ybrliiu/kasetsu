package Kasetsu::UseCase::Game::Command::DevelopFarm;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with qw(
  Kasetsu::UseCase::Game::Command::Role
  Kasetsu::UseCase::Game::Command::RequiresOwnTownRole
);

use List::Util qw( min );

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($town, $player) = ($self->player_town, $self->player);
  
    my $increase_raw = int(
      ( $player->intellect + $player->book->power ) / 20
      + rand( ( $player->intellect + $player->book->power ) / 40 )
    );
    my $increase = min($town->farm + $increase_raw, $town->farm_max) - $town->farm;
    $town->farm( $town->farm + $increase );
  
    $player->contribution($player->contribution + 30);
    $player->abilities->intellect->increment_exp();
    $self->player_logger
      ->log_with_month($town->name . "の農業を<font color=red>+${increase}</font>開発しました。");
  };
}

install_method store => [], Any, sub ($self) {
  $self->towns_file->store_row($self->player_town);
};

__PACKAGE__->meta->make_immutable;

1;
