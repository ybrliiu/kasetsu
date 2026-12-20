package Kasetsu::UseCase::Game::Command::Battle;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant PlayerDTO             => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerAbilitiesExpDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player::AbilitiesExp';
use constant TownDTO               => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use constant CountryDTO            => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';
use constant TownDefenderDTO       => 'Kasetsu::Infrastructure::TextDatabase::DTO::TownDefender';

use aliased 'Kasetsu::UseCase::Core::GameYM';
use aliased 'Kasetsu::UseCase::Core::MaybeCountry';
use aliased 'Kasetsu::UseCase::Core::MaybeCountryFactory';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::TownDefenders';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::TownAdjacency';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Attacker';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Defender';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::DefenderLogger';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Runner' => 'BattleRunner', qw( BattleResult );

use Time::Piece;
use List::Util qw( first max );
use Kasetsu::UseCase::Core::Logger qw( log_game log_game_summary );

sub town_to_invade_index($self) { $self->player_command->extra_3 }

has towns_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('towns') },
);

has towns => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[TownDTO] ],
  lazy    => 1,
  builder => sub ($self) { $self->towns_file->fetch_all_rows() },
);

has town_to_invade => (
  is      => 'ro',
  isa     => InstanceOf[TownDTO],
  lazy    => 1,
  builder => sub ($self) { first { $_->index == $self->town_to_invade_index } $self->towns->@* },
);

has countries_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('countries') },
);

has countries => (
  is      => 'rw',
  isa     => ArrayRef[ InstanceOf[CountryDTO] ],
  lazy    => 1,
  builder => sub ($self) { $self->countries_file->fetch_all_rows() },
);

has town_defenders_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('town_defenders') },
);

has town_defenders => (
  is      => 'rw',
  isa     => ArrayRef[ InstanceOf[TownDefenderDTO] ],
  lazy    => 1,
  builder => sub ($self) { $self->town_defenders_file->fetch_all_rows() },
);

has first_town_defender => (
  is      => 'ro',
  isa     => Maybe[ InstanceOf[TownDefenderDTO] ],
  lazy    => 1,
  builder => sub ($self) { first { $_->town_index == $self->town_to_invade_index } $self->town_defenders->@* },
);

has defender_file => (
  is      => 'ro',
  isa     => Maybe[ InstanceOf[SingleRowFile] ],
  lazy    => 1,
  builder => sub ($self) {
    if ( $self->first_town_defender ) {
      my $player_id = $self->first_town_defender->player_id;
      return TextDatabase->database->get_collection('players')->file_of_id($player_id);
    }
    return undef;
  },
);

has defender => (
  is      => 'ro',
  isa     => InstanceOf[Defender],
  lazy    => 1,
  builder => '_build_defender',
);

install_method _build_defender => [], InstanceOf[Defender], sub ($self) {
  my $maybe_defender_file = $self->defender_file;
  if ( defined $maybe_defender_file ) {
    return Defender->new(dto => $maybe_defender_file->fetch_row());
  }
  return $self->_create_wall_defender();
};

install_method _create_wall_defender => [], InstanceOf[Defender], sub ($self) {
  my $defending_town = $self->town_to_invade;
  my $player_ability_exp =
    PlayerAbilitiesExpDTO->new( map { $_ => 0 } qw[ force intellect leadership popular soldier_id battle_win_count ] );
  return Defender->new(
    dto => PlayerDTO->new(
      id               => 0,
      name             => '城壁',
      soldier_count    => $defending_town->wall,
      force            => int( $defending_town->wall_durability / 15 ) + 30,
      weapon_index     => 0,
      soldier_training => 60,
      abilities_exp    => $player_ability_exp,
      contribution     => 0,
    ),
    is_wall => 1,
  );
};

has defender_logger => (
  is      => 'ro',
  isa     => InstanceOf[DefenderLogger],
  lazy    => 1,
  builder => sub ($self) {
    DefenderLogger->new(
      player    => $self->defender,
      time      => $self->time,
      game_date => $self->player_logger->game_date,
    );
  },
);

# 戦闘処理用のPlayerクラスであるAttackerクラスを作っており,
# CommandExecutorPlayer との使い分けを考えながらコードを読み書きするのは大変なので全てAttackerでできるようにしている
has attacker => (
  is      => 'ro',
  isa     => InstanceOf[Attacker],
  lazy    => 1,
  builder => sub ($self) {
    Attacker->new(
      player    => $self->player,
      countries => $self->countries,
    );
  },
);

has time => (
  is      => 'ro',
  isa     => InstanceOf['Time::Piece'],
  lazy    => 1,
  builder => sub ($self) { $self->player_logger->time },
);

has battle_result => (
  is  => 'rw',
  isa => BattleResult,
);

has is_country_destroyed => (
  is      => 'rw',
  isa     => Bool,
  default => 0,
);

has game_ym => (
  is      => 'ro',
  isa     => InstanceOf[GameYM],
  lazy    => 1,
  builder => sub ($self) {
    GameYM->new(
      year_of_game_start => IndexIni->YEAR_OF_GAME_START,
      game_date_dto      => $self->player_logger->game_date,
    );
  },
);

install_method on_try_execute => [], Maybe[Str], sub ($self) {
  my ($attacker, $town, $town_to_invade) = ($self->attacker, $self->attacker->town, $self->town_to_invade);

  if ( $town_to_invade->country_id == $attacker->country_id ) {
    return '自国には攻められません。';
  }
  if ( !TownAdjacency->are_adjacent($town, $town_to_invade) ) {
    return $town_to_invade->name . 'には隣接していません。';
  }
  if ( $attacker->soldier_count <= 0 ) {
    return '兵0では攻められません。';
  }

  my $country_to_invade = $self->_country_to_invade();
  if( $country_to_invade->is_exists && $country_to_invade->months_since_founding < IndexIni->PROTECTION_MONTHS_AFTER_FOUNDING ) {
    return $country_to_invade->name
      . '国にはまだ攻められません。（' . $country_to_invade->months_since_founding . 'ターン）';
  }

  my $country = $self->attacker->country;
  if ( $country->months_since_founding < IndexIni->PROTECTION_MONTHS_AFTER_FOUNDING ) {
    return $country->name
      . '国はまだ攻められません。（' . $country->months_since_founding . 'ターン）';
  }

  return undef;
};

install_method _country_to_invade => [], InstanceOf[MaybeCountry], sub ($self) {
  my $country = first { $_->id == $self->town_to_invade->country_id } $self->countries->@*;
  defined $country ? MaybeCountry->new(dto => $country) : MaybeCountryFactory->create_none_country();
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($attacker, $defender, $attacker_logger, $defender_logger) =
      ($self->attacker, $self->defender, $self->player_logger, $self->defender_logger);

    $attacker->abilities->force->increment_exp();
    $attacker->contribution($attacker->contribution + 20);

    my $msg = $attacker->country->name . '国の'
      . $attacker->name . 'は' . $self->town_to_invade->name . 'へ攻め込みました！';
    log_game($msg, $self->time);
    $attacker_logger->log_with_month($msg);
    $defender_logger->log_with_month( $attacker->country->name . '国の'
      . $attacker->name . 'は' . $defender->name . 'と戦闘しました！' );
    
    my $battle_runner = BattleRunner->new(
      attacker        => $attacker,
      attacker_logger => $attacker_logger,
      defender        => $defender,
      defender_logger => $defender_logger,
    );
    my $battle_result = $battle_runner->run();
    $self->battle_result($battle_result);
    $attacker->earned_contribution( int $battle_result->{defender_casualties} / 2 );
    $defender->earned_contribution( int $battle_result->{attacker_casualties} / 2 );

    if ( $defender->is_wall ) {
      my $town_to_invade = $self->town_to_invade;
      $town_to_invade->wall($defender->soldier_count);
      my $wall_durability_lost =
        max( $town_to_invade->wall_durability - int $battle_result->{defender_casualties} / 2, 0 );
      $town_to_invade->wall_durability($wall_durability_lost);
    }

    if ( $battle_result->{result} eq 'win' ) {
      $self->_on_battle_win();
    }
    else {
      $self->_on_battle_lose();
    }

    $attacker->contribution($attacker->contribution + $attacker->earned_contribution);
    $defender->contribution($defender->contribution + $defender->earned_contribution);
  };
}

install_method _on_battle_win => [], Any, sub ($self) {
  my $attacker = $self->attacker;
  $attacker->abilities_exp->battle_win_count( $attacker->abilities_exp->battle_win_count + 1 );

  if ( $self->defender->is_wall ) {
    $self->_capture_town();
  }
  else {
    $self->_defeat_defender();
  }
};

install_method _capture_town => [], Any, sub ($self) {
  my $attacker = $self->attacker;

  $attacker->earned_contribution($attacker->earned_contribution + 50);
  $attacker->town_index( $self->town_to_invade_index );

  my $town_to_invade = $self->town_to_invade;
  # town_to_invade.country_id を変更すると country_to_invade が自国になってしまうので
  my $country_to_invade = $self->_country_to_invade();
  $town_to_invade->country_id( $attacker->country_id );
  $town_to_invade->farm( int $town_to_invade->farm * 0.8 );
  $town_to_invade->business( int $town_to_invade->business * 0.8 );
  $town_to_invade->farmer( int $town_to_invade->farmer * 0.8 );
  $town_to_invade->technology( int $town_to_invade->technology * 0.8 );
  $town_to_invade->loyalty( int $town_to_invade->loyalty * 0.8 );
  $town_to_invade->wall_durability(0);

  $self->player_logger->log('<font color=blue>' . $town_to_invade->name
    . '</font>を手に入れた！<font color=red>' . $attacker->earned_contribution . '</font>の貢献値を得ました！');
  my $msg = '<font color=blue>【支配】</font>[' . $self->game_ym->format() . ']' . $attacker->country->name . '国の' . $attacker->name . 'は' . $town_to_invade->name . 'を支配しました。';
  log_game($msg, $self->time);
  log_game_summary($msg, $self->time);

  $self->town_defenders( TownDefenders->add_to_front($self->town_defenders, $attacker->dto) );

  if ( $country_to_invade->is_exists && $self->country_town_count($country_to_invade) == 0 ) {
    $self->_destroy_country($country_to_invade);
  }
};

install_method country_town_count => InstanceOf[MaybeCountry], PositiveOrZeroInt, sub ($self, $country) {
  scalar grep { $_->country_id == $country->id } $self->towns->@*;
};

install_method _destroy_country => InstanceOf[MaybeCountry], Any, sub ($self, $country) {
  $self->is_country_destroyed(1);
  my @updated_countries = grep { $_->id != $country->id } $self->countries->@*;
  $self->countries(\@updated_countries);

  my $msg = '<font color=red>【滅亡】</font>[' . $self->game_ym->format() . ']'
    . $country->name . '国は滅亡しました。。';
  log_game($msg, $self->time);
  log_game_summary($msg, $self->time);
};

install_method _defeat_defender => [], Any, sub ($self) {
  my ($attacker, $defender, $attacker_logger, $defender_logger) =
    ($self->attacker, $self->defender, $self->player_logger, $self->defender_logger);
  
  $attacker->earned_contribution($attacker->earned_contribution + 30);
  
  my @updated_town_defenders = grep { $_->player_id ne $defender->id } $self->town_defenders->@*;
  $self->town_defenders(\@updated_town_defenders);

  $attacker_logger->log($attacker->name . 'は' . $defender->name
    . 'を倒した！<font color=blue>' . $attacker->earned_contribution . '</font>の貢献を得ました。');
  $defender_logger->log($defender->name . 'は' . $attacker->name
    . 'に敗北した。。<font color=red>' . $defender->earned_contribution . '</font>の貢献を得ました。');
  log_game('<font color=blue>【勝利】</font>' . $attacker->name . 'は' . $defender->name . 'を倒しました！', $self->time);
};

install_method _on_battle_lose => [], Any, sub ($self) {
  my ($attacker, $defender, $attacker_logger, $defender_logger) =
    ($self->attacker, $self->defender, $self->player_logger, $self->defender_logger);

  $defender->earned_contribution($defender->earned_contribution + 30);

  $attacker_logger->log($attacker->name . 'は' . $defender->name . 'に敗北した。。<font color=red>' . $attacker->earned_contribution . '</font>の貢献を得ました。');
  $defender_logger->log($defender->name . 'は' . $attacker->name . 'を倒した！<font color=blue>' . $defender->earned_contribution . '</font>の貢献を得ました。');
  log_game('<font color=red>【敗北】</font>' . $attacker->name . 'は' . $defender->name . 'に敗北しました。。', $self->time);
};

install_method store => [], Any, sub ($self) {
  if ( $self->battle_result->{result} eq 'win' ) {
    $self->town_defenders_file->store_all_rows($self->town_defenders);
  }

  if ( $self->defender->is_wall ) {
    $self->towns_file->store_row($self->town_to_invade);
    if ( $self->is_country_destroyed ) {
      $self->countries_file->store_all_rows($self->countries);
    }
  }
  else {
    $self->defender_file->store_row($self->defender->dto);
  }
};

__PACKAGE__->meta->make_immutable;

1;

__END__

