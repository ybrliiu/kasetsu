package Kasetsu::UseCase::Game::Command::ReinforceWallDurability;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );

use constant WALL_DURABILITY_MAX => 999;

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($town, $player) = ($self->player->town, $self->player);
  
    my $increase_raw = int(
      ( $player->intellect + $player->book->power ) / 20
      + rand( ( $player->intellect + $player->book->power ) / 40 )
    );
    my $increase = min($town->wall_durability + $increase_raw, WALL_DURABILITY_MAX) - $town->wall_durability;
    $town->wall_durability( $town->wall_durability + $increase );
  
    $player->contribution($player->contribution + 30);
    $player->abilities->intellect->increment_exp();
    $self->player_logger
      ->log_with_month($town->name . "の城壁耐久力を<font color=red>+${increase}</font>強化しました。");
  };
}

install_method store => [], Any, sub ($self) {
  TextDatabase->database->get_collection('towns')->store_row($self->player->town);
};

__PACKAGE__->meta->make_immutable;

1;
