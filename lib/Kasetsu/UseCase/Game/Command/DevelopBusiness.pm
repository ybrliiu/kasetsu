package Kasetsu::UseCase::Game::Command::DevelopBusiness;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($town, $player) = ($self->player->town, $self->player);
  
    my $increase_raw = int(
      ( $player->intellect + $player->book->power ) / 20
      + rand( ( $player->intellect + $player->book->power ) / 40 )
    );
    my $increase = min($town->business + $increase_raw, $town->business_max) - $town->business;
    $town->business( $town->business + $increase );
  
    $player->contribution($player->contribution + 30);
    $player->abilities->intellect->increment_exp();
    $self->player_logger
      ->log_with_month($town->name . "の商業を<font color=red>+${increase}</font>発展させました。");
  };
}

install_method store => [], Any, sub ($self) {
  TextDatabase->database->get_collection('towns')->store_row($self->player->town);
};

__PACKAGE__->meta->make_immutable;

1;
