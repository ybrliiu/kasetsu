package Kasetsu::UseCase::Game::Command::DevelopTechnology;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );

use constant TECHNOLOGY_MAX => 100;

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($town, $player) = ($self->player->town, $self->player);
  
    my $increase_raw = int(
      ( $player->intellect + $player->book->power ) / 20
      + rand( ( $player->intellect + $player->book->power ) / 40 )
    );
    my $increase = min($town->technology + $increase_raw, TECHNOLOGY_MAX) - $town->technology;
    $town->technology( $town->technology + $increase );
  
    $player->contribution($player->contribution + 30);
    $player->abilities->intellect->increment_exp();
    $self->player_logger
      ->log_with_month($town->name . "の技術を<font color=red>+${increase}</font>開発しました。");
  };
}

install_method store => [], Any, sub ($self) {
  TextDatabase->database->get_collection('towns')->store_row($self->player->town);
};

__PACKAGE__->meta->make_immutable;

1;
