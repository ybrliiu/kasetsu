package Kasetsu::UseCase::Game::PlayersTurnProcessor;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerTurnLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerTurnLog';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::SalaryReceiver';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::RankUpService';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor';

use Time::Piece;
use File::Spec;
use Kasetsu::Home qw( detect_home_dir );
use Kasetsu::UseCase::Core::Logger qw( log_game );
use Encode qw( decode_utf8 );

install_method process => InstanceOf['Time::Piece'], Any, sub ($class, $time) {

  # プレイヤー更新処理中に別プロセスが同じ処理を行わないようにディレクトリでロックする
  my $locker = do {
    my $dir_path = File::Spec->catfile( detect_home_dir(), 'script', IndexIni->PLAYERS_TURN_PROCESSOR_LOCK_DIR );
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

    my $command_executable_player_files = $class->_filter_command_executable_player_files({
      players_and_files => \@players_and_files,
      time => $time,
      game_date => $game_date,
    });
    for my $player_file (@$command_executable_player_files) {
      my $player = $player_file->fetch_row();
      my $player_logger = PlayerLogger->new(
        player    => $player,
        game_date => $game_date,
        time      => $time
      );

      if ($game_date->month == 1) {
        my $towns = $db->get_collection('towns')->fetch_all_rows();
        my $salary = SalaryReceiver->receive_salary_in_money(
          player => $player,
          towns  => $towns,
          total_player_contribution_of_country => $total_player_contribution_of_country_id->{ $player->country_id } || 1,
        );
        RankUpService->try_rank_up($player, $player_logger);
        $player_logger->log_with_month('税金で<font color=red>' . $salary . '</font>の金を徴収しました。');
      }
      elsif ($game_date->month == 7) {
        my $towns = $db->get_collection('towns')->fetch_all_rows();
        my $salary = SalaryReceiver->receive_salary_in_rice(
          player => $player,
          towns  => $towns,
          total_player_contribution_of_country => $total_player_contribution_of_country_id->{ $player->country_id } || 1,
        );
        RankUpService->try_rank_up($player, $player_logger);
        $player_logger->log_with_month('収穫で<font color=red>' . $salary . '</font>の食料を収穫しました。');
      }

      # 次回のコマンド実行時刻に更新
      $player->command_execute_at( $player->command_execute_at + IndexIni->UPDATE_TIME_PER_TURN );
      $player_file->store_row($player);

      # コマンド実行
      CommandExecutor->execute($player, $player_logger);

      if ( $player->idle_turns > IndexIni->MAX_IDLE_TURN ) {
        $class->_delete_idle_player($player);
        log_game("[放置]：@{[ $player->name ]}は削除されました。", $time);
        next;
      }

      $class->_pay_rice_to_soldiers($player, $player_logger);

      if ( IndexIni->IS_PLAYER_TURN_LOG_AVAILABLE ) {
        my $executed_at = localtime($player->command_execute_at);
        my $msg = $player->name . 'を更新 ' . "(@{[ decode_utf8 $executed_at->strftime('%d日 %H:%M:%S') ]})";
        my $player_turn_log = PlayerTurnLogDTO->new(line => $msg);
        $db->get_collection('player_turn_logs')->append_row($player_turn_log);
      }

      # プレイヤーデータの更新を保存
      $player_file->store_row($player);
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

install_method _filter_command_executable_player_files => +{
  players_and_files => ArrayRef[ Tuple[ InstanceOf[PlayerDTO], InstanceOf[SingleRowFile] ] ],
  time => InstanceOf['Time::Piece'],
  game_date => InstanceOf[GameDateDTO],
}, ArrayRef[ InstanceOf[SingleRowFile] ], sub ($class, $args) {
  my ($players_and_files, $time, $game_date) = @$args{qw( players_and_files time game_date )};
  my @executable_player_files =
    map { $_->[1] }
    grep {
      my $player = $_->[0];
      $player->command_execute_at < $game_date->month_end_at
        && $player->command_execute_at + IndexIni->UPDATE_TIME_PER_TURN < $time->epoch
    }
    @$players_and_files;
  return \@executable_player_files;
};

install_method _delete_idle_player => InstanceOf[PlayerDTO], Any, sub ($class, $player) {
  my $db = TextDatabase->database;
  my $player_file = $db->get_collection('players')->file_of_id($player->id);
  $player_file->delete();
  my $player_log_file = $db->get_collection('player_logs')->file_of_id($player->id);
  $player_log_file->delete();
  my $player_command_file = $db->get_collection('player_commands')->file_of_id($player->id);
  $player_command_file->delete();
};

install_method _pay_rice_to_soldiers => [
  InstanceOf[PlayerDTO], InstanceOf[PlayerLogger]
], Any, sub ($class, $player, $player_logger) {
  $player->rice( $player->rice - $player->soldier_count );
  if ($player->rice < 0) {
    $player->rice(0);
    $player->soldier_count(0);
    $player_logger->log_with_month('<font color=red>【脱走】</font>:米を支払えず兵が脱走しました！');
  }
};

1;

__END__

