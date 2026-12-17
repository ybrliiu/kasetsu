package Kasetsu::UseCase::Game::Command::DistributeRice;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );

use constant LOYALTY_MAX => 100;

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($town, $player) = ($self->player->town, $self->player);
  
    my $increase_raw = int( $player->popular / 20 + rand($player->popular) / 40 );
    my $increase = min($town->loyalty + $increase_raw, LOYALTY_MAX) - $town->loyalty;
    $town->loyalty( $town->loyalty + $increase );
  
    $player->contribution($player->contribution + 30);
    $player->abilities->popular->increment_exp();
    $self->player_logger
      ->log_with_month($town->name . "の民忠が<font color=red>+${increase}</font>上がりました。");
  };
}

install_method store => [], Any, sub ($self) {
  TextDatabase->database->get_collection('towns')->store_row($self->player->town);
};

__PACKAGE__->meta->make_immutable;

1;
