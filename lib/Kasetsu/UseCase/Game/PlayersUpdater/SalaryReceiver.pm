package Kasetsu::UseCase::Game::PlayersUpdater::SalaryReceiver;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::PlayerWithRank';

use List::Util qw( sum0 min );
use Types::Common::Numeric qw( PositiveInt );

install_method receive_salary_in_money => [ InstanceOf[PlayerDTO], PositiveInt ], Any,
sub ($class, $player, $total_player_contribution_of_country) {
  my $country_income = $class->_calc_country_money_income($player);
  my $salary = int(
    ( $country_income * $player->contribution / $total_player_contribution_of_country )
    + ( $player->contribution * 1.3 )
  );
  my $max_salary = $class->_calc_max_salary($player);
  $player->money( $player->money + min( $salary, $max_salary ) );
};

install_method _calc_country_money_income => InstanceOf[PlayerDTO], Int, sub ($class, $player) {
  my $db = TextDatabase->database;
  my $towns = $db->get_collection('towns')->fetch_all_rows();
  sum0 map { int $_->business * 8 * $_->farmer / 10000 }
    grep { $_->country_id == $player->country_id } @$towns;
};

install_method _calc_max_salary => InstanceOf[PlayerDTO], Int, sub ($class, $player) {
  my $player_with_rank = PlayerWithRank->new(
    player => $player,
    ranks => IndexIni->RANKS,
    points_to_next_rank => IndexIni->POINTS_TO_NEXT_RANK,
  );
  1000 + $player_with_rank->rank_num() * 150;
};

install_method receive_salary_in_rice => [ InstanceOf[PlayerDTO], PositiveInt ], Any,
sub ($class, $player, $total_player_contribution_of_country) {
  my $country_income = $class->_calc_country_rice_income($player);
  my $salary = int(
    ( $country_income * $player->contribution / $total_player_contribution_of_country )
    + ( $player->contribution * 1.3 )
  );
  my $max_salary = $class->_calc_max_salary($player);
  $player->rice( $player->rice + min( $salary, $max_salary ) );
};

install_method _calc_country_rice_income => InstanceOf[PlayerDTO], Int, sub ($class, $player) {
  my $db = TextDatabase->database;
  my $towns = $db->get_collection('towns')->fetch_all_rows();
  sum0 map { int $_->farm * 8 * $_->farmer / 10000 }
    grep { $_->country_id == $player->country_id } @$towns;
};

1;
