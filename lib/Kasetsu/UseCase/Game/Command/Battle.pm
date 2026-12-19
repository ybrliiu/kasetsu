package Kasetsu::UseCase::Game::Command::Battle;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use Kasetsu::Infrastructure::TextDatabase;
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

sub town_to_invade_id($self) { $self->player_command->extra_3 }

has towns_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('towns') },
);

has town_to_invade => (
  is       => 'ro',
  isa      => InstanceOf[TownDTO],
  lazy => 1,
  builder  => sub ($self) { $self->towns_file->fetch_row_by_index($self->town_to_invade_id) },
);

has countries_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('countries') },
);

has country_to_invade => (
  is       => 'ro',
  isa      => InstanceOf[CountryDTO],
  lazy => 1,
  builder  => sub ($self) { $self->countries_file->fetch_row_by_index($self->town_to_invade->country_id) },
);

install_method on_try_execute => [], Maybe[Str], sub ($self) {
  my ($player, $town, $town_to_invade) = ($self->player, $self->player->town, $self->town_to_invade);

  if ( $town_to_invade->country_id == $player->country_id ) {
    return '自国には攻められません。';
  }

  my $distance = max( abs($town->x - $town_to_invade->x), abs($town->y - $town_to_invade->y) );
  if ( $distance != 1 ) {
    return $town_to_invade->name . 'には隣接していません。';
  }
  if ( $player->soldier_count <= 0 ) {
    return '兵0では攻められません。';
  }

  # if($zvhit && $xvmark < IndexIni->PROTECTION_MONTHS_AFTER_FOUNDING ) {
  #  &K_LOG("$mmonth月:$xvname国にはまだ攻められません。（$xvmarkターン）");
  # if($xmark < IndexIni->POST_FOUNDING_PROTECTION_MONTHS ){
  # &K_LOG("$mmonth月:$xname国はまだ攻められません。（$xmarkターン）");
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
  };
}

__PACKAGE__->meta->make_immutable;

1;

__END__

# BattleCommand実装

建国を establish -> founding にする

Battle
Battle/Player
      /Attacker extends Player
      /Defender extends Player
      /Player/WithCountryPosition - 攻撃力/守備力計算に利用
      /Player/WithSoldeir         - 攻撃力/守備力計算に利用
      /Loop
      /Loop/Turn

