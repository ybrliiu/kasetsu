package Kasetsu::UseCase::Game::PlayersUpdater;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::SalaryReceiver';
use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::RankUpService';

use Time::Piece;
use File::Spec;
use Kasetsu::Home qw( detect_home_dir );
use Kasetsu::UseCase::Core::Logger qw( log_player );

install_method update => InstanceOf['Time::Piece'], Any, sub ($class, $time) {

  # プレイヤー更新処理中に別プロセスが同じ処理を行わないようにディレクトリでロックする
  my $locker = do {
    my $dir_path = File::Spec->catfile( detect_home_dir(), 'script', IndexIni->PLAYERS_UPDATER_LOCK_DIR );
    ProcessExclusiveLocker->new(dirname => $dir_path);
  };
  $locker->lock();

  try {
    my $db = TextDatabase->database;
    my $game_date = $db->get_collection('game_date')->fetch_row();
    my @players_and_files = map { [ $_->fetch_row(), $_ ] } $db->get_collection('players')->all_exists_files()->@*;

    # 1, 7月は給料付与処理が行われ, その際に国ごとに貢献値合計を利用するためループ外で予め計算しておく
    my $total_player_contribution_of_country_id = {};
    if ($game_date->month == 1 || $game_date->month == 7) {
      my @players = map { $_->[0] } @players_and_files;
      $total_player_contribution_of_country_id =
        $class->_calc_total_player_contribution_of_countries(\@players);
    }

    my $command_executable_players_and_files = $class->_filter_command_executable_players_and_files({
      players_and_files => \@players_and_files,
      time => $time,
      game_date => $game_date,
    });
    for my $player_and_file (@$command_executable_players_and_files) {
      my ($player, $player_file) = @$player_and_file;

      if ($game_date->month == 1) {
        my $salary =
          SalaryReceiver->receive_salary_in_money($player, $total_player_contribution_of_country_id->{ $player->country_id } || 1);

        RankUpService->try_rank_up(
          player => $player,
          game_date => $game_date,
          time => $time
        );

        log_player($player, $game_date->month . '月:税金で<font color=red>' . $salary . '</font>の金を徴収しました。', $time);
      }
      elsif ($game_date->month == 7) {
        my $salary =
          SalaryReceiver->receive_salary_in_rice($player, $total_player_contribution_of_country_id->{ $player->country_id } || 1);

        RankUpService->try_rank_up(
          player => $player,
          game_date => $game_date,
          time => $time
        );

        log_player($player, $game_date->month . '月:収穫で<font color=red>' . $salary . '</font>の食料を収穫しました。', $time);
      }

      # 次回のコマンド実行時刻に更新
      $player->command_execute_at( $player->command_execute_at + IndexIni->UPDATE_TIME_PER_TURN );
      $player_file->store_row($player);

      # コマンドデータオープン
      # 各コマンドの実行
      # 兵士への米支払い + 脱走処理
      # 各能力の上昇処理
      # プレイヤー更新ログへの記録
    }
  }
  catch($e) {
    $locker->unlock();
    die $e;
  };

  $locker->unlock();
};

install_method _calc_total_player_contribution_of_countries => ArrayRef[ InstanceOf[PlayerDTO] ], HashRef[Int], sub ($class, $players) {
  my %total_player_contribution_of_country_id;
  for my $player (@$players) {
    $total_player_contribution_of_country_id{ $player->country_id } += $player->contribution;
  }
  \%total_player_contribution_of_country_id;
};

install_method _filter_command_executable_players_and_files => +{
  players_and_files => ArrayRef[ Tuple[ InstanceOf[PlayerDTO], InstanceOf[SingleRowFile] ] ],
  time => InstanceOf['Time::Piece'],
  game_date => InstanceOf[GameDateDTO],
}, ArrayRef[ Tuple[ InstanceOf[PlayerDTO], InstanceOf[SingleRowFile] ] ], sub ($class, $args) {
  my ($players_and_files, $time, $game_date) = @$args{qw( players_and_files time game_date )};
  my @executable_player_and_files =
    grep {
      my $player = $_->[0];
      $player->command_execute_at < $game_date->month_end_at
        && $player->command_execute_at + IndexIni->UPDATE_TIME_PER_TURN < $time->epoch
    }
    @$players_and_files;
  return \@executable_player_and_files;
};

1;

__END__

各月ごとのプレイヤーデータの更新処理

構成内容
- [x] ディレクトリロック
- [x] 給料(金/米)の受取
- [x] 階級の上昇
- [x] command_execute_at の更新
- 各コマンドの実行
- 兵士への米支払い + 脱走処理
- 各能力の上昇処理
- プレイヤー更新ログへの記録

各能力の上昇処理 こんな感じで?
=for
  PlayerWithAbilitiesGrowthRole
    + abilities_growth: AbilitiesGrowth
    - to_player_dto
  AbilitiesGrowth
    + force: AbilityGrowth
    + intellect: AbilityGrowth
    + leadership: AbilityGrowth
    + popular:AbilityGrowth
    - increment_exp(name)
    - add_exp(name)
  AbilityGrowth
    + value
    + exp
    - increment_exp
    - add_exp
=cut

