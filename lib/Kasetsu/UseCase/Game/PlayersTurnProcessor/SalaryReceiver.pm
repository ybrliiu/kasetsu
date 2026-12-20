package Kasetsu::UseCase::Game::PlayersTurnProcessor::SalaryReceiver;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant TownDTO   => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::PlayerWithRank';

use List::Util qw( sum0 min );
use Types::Common::Numeric qw( PositiveInt PositiveOrZeroInt );

install_method receive_salary_in_money => +{
  player => InstanceOf[PlayerDTO],
  towns  => ArrayRef[ InstanceOf[TownDTO] ],
  total_player_contribution_of_country => PositiveInt,
}, PositiveOrZeroInt,
sub ($class, $args) {
  my ($player, $towns, $total_player_contribution_of_country) =
    @$args{qw( player towns total_player_contribution_of_country )};

  my $country_income = $class->_calc_country_money_income($player, $towns);
  my $raw_salary = int(
    ( $country_income * $player->contribution / $total_player_contribution_of_country )
    + ( $player->contribution * 1.3 )
  );
  my $max_salary = PlayerWithRank->new(
    dto => $player,
    ranks => IndexIni->RANKS,
    points_to_next_rank => IndexIni->POINTS_TO_NEXT_RANK,
  )->calc_max_salary();
  my $salary = min($raw_salary, $max_salary);
  $player->money($player->money + $salary);
  $salary;
};

install_method _calc_country_money_income => [
  InstanceOf[PlayerDTO],
  ArrayRef[ InstanceOf[TownDTO] ]
], Int, sub ($class, $player, $towns) {
  sum0 map { int $_->business * 8 * $_->farmer / 10000 }
    grep { $_->country_id == $player->country_id } @$towns;
};

install_method receive_salary_in_rice => +{
  player => InstanceOf[PlayerDTO],
  towns  => ArrayRef[ InstanceOf[TownDTO] ],
  total_player_contribution_of_country => PositiveInt,
}, PositiveOrZeroInt,
sub ($class, $args) {
  my ($player, $towns, $total_player_contribution_of_country) =
    @$args{qw( player towns total_player_contribution_of_country )};

  my $country_income = $class->_calc_country_rice_income($player, $towns);
  my $raw_salary = int(
    ( $country_income * $player->contribution / $total_player_contribution_of_country )
    + ( $player->contribution * 1.3 )
  );
  my $max_salary = PlayerWithRank->new(
    dto => $player,
    ranks => IndexIni->RANKS,
    points_to_next_rank => IndexIni->POINTS_TO_NEXT_RANK,
  )->calc_max_salary();
  my $salary = min($raw_salary, $max_salary);
  $player->rice($player->rice + $salary);
  $salary;
};

install_method _calc_country_rice_income => [ 
  InstanceOf[PlayerDTO],
  ArrayRef[ InstanceOf[TownDTO] ]
], Int, sub ($class, $player, $towns) {
  sum0 map { int $_->farm * 8 * $_->farmer / 10000 }
    grep { $_->country_id == $player->country_id } @$towns;
};

1;
