package Kasetsu::UseCase::Game::PlayersUpdater::RankUpService;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::PlayerWithRank';

use Time::Piece;
use Types::Common::Numeric qw( PositiveOrZeroInt );

install_method try_rank_up => [ InstanceOf[PlayerDTO], InstanceOf[PlayerLogger] ], Any, sub ($class, $player, $player_logger) {
  my $earned_contribution_since_rank_up =
    $player->rank_points % IndexIni->POINTS_TO_NEXT_RANK + $player->contribution;
  $player->rank_points( $player->rank_points + $player->contribution );
  $player->contribution(0);

  if ( $earned_contribution_since_rank_up >= IndexIni->POINTS_TO_NEXT_RANK ) {
    my $growth_ability_name = $class->_ability_grow_with_rank_up($player);
    my $player_with_rank = PlayerWithRank->new(
      player => $player,
      ranks => IndexIni->RANKS,
      points_to_next_rank => IndexIni->POINTS_TO_NEXT_RANK,
    );
    $player_logger->log_with_month("【<font color=red>昇格</font>】${growth_ability_name}が1上がりました！");
    $player_logger->log_with_month('【<font color=red>昇格</font>】' . $player_with_rank->rank . 'になった！給与の最大支給額が<font color=red>' . $player_with_rank->calc_max_salary() . '</font>になった！');
  }
};

install_method _ability_grow_with_rank_up => InstanceOf[PlayerDTO], Enum[qw( 武力 知力 統率力 )], sub ($class, $player) {
  my @abilities = (
    +{ attribute => 'force', name => '武力' },
    +{ attribute => 'intellect', name => '知力' },
    +{ attribute => 'leadership', name => '統率力' },
  );
  my $ability_num = $class->_choose_ability_index(scalar @abilities);
  my $ability_attribute = $abilities[$ability_num]->{attribute};
  $player->$ability_attribute( $player->$ability_attribute + 1 );
  $abilities[$ability_num]->{name};
};

# mockできるように切り出し
install_method _choose_ability_index => PositiveOrZeroInt, PositiveOrZeroInt, sub ($class, $ability_num) {
  int rand $ability_num;
};

1;
