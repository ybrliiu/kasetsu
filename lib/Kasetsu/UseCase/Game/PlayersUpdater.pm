package Kasetsu::UseCase::Game::PlayersUpdater;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::PlayerWithRank';

use List::Util qw( sum0 );

install_method update => [ InstanceOf[GameDateDTO], InstanceOf['Time::Piece'] ], Any, sub ($class, $game_date, $time) {
};

# 階級計算用のユーザを作ると良さそう
# PlayersUpdater::LankPlayer

install_method receive_salary_in_money => [], [], sub {
};

install_method receive_salary_in_rice => [], [], sub {
};

install_method calc_country_money_income => InstanceOf[PlayerDTO], Int, sub ($class, $player) {
  my $db = TextDatabase->database;
  my $towns = $db->get_collection('towns')->fetch_all_rows();
  sum0 map { int $_->business * 8 * $_->farmer / 10000 }
    grep { $_->country_id == $player->country_id } @$towns;
};

install_method calc_country_rice_income => [], [], sub {
};

install_method calc_total_player_contribution_of_countries => [], Dict[Int], sub {
  my $db = TextDatabase->database;
  my $countries = $db->get_collection('countries')->fetch_all_rows();
  my @players = map { $_->fetch_row() } $db->get_collection('players')->all_exists_files()->@*;
  my %total_player_contribution_of_country_id;
  for my $player (@players) {
    $total_player_contribution_of_country_id{ $player->country_id } += $player->contribution;
  }
  \%total_player_contribution_of_country_id;
};

install_method calc_max_salary => [], [], sub {
};

sub search_command_executable_users {
  my $db = TextDatabase->database;
  my $game_date = $db->get_collection('game_date')->fetch_row();
  my $current_time = time;
  my @users =
    grep {
      $_->command_execute_at < $game_date->month_end_at &&
      $_->command_execute_at < $current_time - IndexIni->UPDATE_TIME_PER_TURN 
    }
    map { $_->fetch_row() }
    $db->get_collection('users')->all_exists_files()->@*;
  return \@users;
}

1;

__END__

各月ごとのプレイヤーデータの更新処理

構成内容
- 給料(金/米)の受取
- 階級の上昇
- command_execute_at の更新
- 各コマンドの実行
- 兵士への米支払い + 脱走処理
- 各能力の上昇処理
- プレイヤー更新ログへの記録

