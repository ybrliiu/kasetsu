package Kasetsu::UseCase::Game::CommandExecutor;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerCommandDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerCommand';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';

use aliased 'Kasetsu::UseCase::Game::Command::DevelopFarm';
use aliased 'Kasetsu::UseCase::Game::Command::DevelopBusiness';
use aliased 'Kasetsu::UseCase::Game::Command::ReinforceWall';
use aliased 'Kasetsu::UseCase::Game::Command::DistributeRice';
use aliased 'Kasetsu::UseCase::Game::Command::Conscript';
use aliased 'Kasetsu::UseCase::Game::Command::TrainSoldiers';
use aliased 'Kasetsu::UseCase::Game::Command::DefendTown';
# use aliased 'Kasetsu::UseCase::Game::Command::Battle';
use aliased 'Kasetsu::UseCase::Game::Command::TradeRice';
use aliased 'Kasetsu::UseCase::Game::Command::Move';
use aliased 'Kasetsu::UseCase::Game::Command::JoinCountry';
use aliased 'Kasetsu::UseCase::Game::Command::BuyWeapon';
use aliased 'Kasetsu::UseCase::Game::Command::BuyBook';
use aliased 'Kasetsu::UseCase::Game::Command::RecruitPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::ImproveAbility';
use aliased 'Kasetsu::UseCase::Game::Command::AssembleUnit';
use aliased 'Kasetsu::UseCase::Game::Command::DevelopTechnology';
use aliased 'Kasetsu::UseCase::Game::Command::ReinforceWallDurability';

use Time::Piece;
use List::Util qw( first );

install_method execute => [ InstanceOf[PlayerDTO], InstanceOf[PlayerLogger] ], Any, sub ($class, $player, $player_logger) {
  my $exec_player_command = $class->_shift_player_command($player);
  my $command =
    first { $_->id == ($exec_player_command->command_id || 0) }
    PerlFileDatabase->database->get_file('commands')->get_all_rows()->@*;
  die 'コマンドデータが存在しません' unless defined $command;
  my $command_class = +{
    1 => DevelopFarm,
    2 => DevelopBusiness,
    3 => ReinforceWall,
    8 => DistributeRice,
    10 => Conscript,
    11 => TrainSoldiers,
    12 => DefendTown,
    # 18 => Battle,
    19 => TradeRice,
    20 => Move,
    21 => JoinCountry,
    22 => BuyWeapon,
    23 => BuyBook,
    25 => RecruitPlayer,
    27 => ImproveAbility,
    28 => AssembleUnit,
    29 => DevelopTechnology,
    30 => ReinforceWallDurability,
  }->{ $command->id };
  if ( !defined $command_class ) {
    $player->idle_turns( $player->idle_turns + 1 );
    $player_logger->log_with_month("何も実行しませんでした。");
    return;
  }
  my $command_executor_player = CommandExecutorPlayer->new(
    dto   => $player,
    towns => TextDatabase->database->get_collection('towns')->fetch_all_rows(),
  );
  $command_class->new(
    command        => $command,
    player_command => $exec_player_command,
    player         => $command_executor_player,
    player_logger  => $player_logger,
  )->execute();

  my $growth_ability_name_and_values = $command_executor_player->apply_growth_abilities();
  for my $growth_ability_name_and_value (@$growth_ability_name_and_values) {
    my ($ability_name_ja, $growth_value) = @$growth_ability_name_and_value{qw( name_ja growth_value )};
    $player_logger->log_with_month("<font color=red>【上昇】</font>:@{[ $player->name ]}の${ability_name_ja}が${growth_value}上がった！");
  }
};

install_method _shift_player_command => InstanceOf[PlayerDTO], InstanceOf[PlayerCommandDTO], sub ($class, $player) {
  my $player_command_file = TextDatabase->database->get_collection('player_commands')->file_of_id($player->id);
  my @player_commands = $player_command_file->fetch_all_rows()->@*;
  my $exec_player_command = shift @player_commands;
  push @player_commands, PlayerCommandDTO->new(
    command_id => 0,
    map { $_ => '' } qw( description entered_at extra_1 extra_2 extra_3 extra_4 )
  );
  $player_command_file->store_all_rows(\@player_commands);
  $exec_player_command;
}; 

1;

__END__

テスト
BattleCommand実装
GameLoggerの作成
GameSummaryLoggerの作成
requires_condition_on_execute なコマンドの仕組み考える AssembleUnit に適用
無所属国の判定ロジックをどこにまとめるか
すべてのapply_effectの最後でPlayerLoggerにログを残しているのなら...返り値をMaybe[Str]にしてRoleの方でログ出してもいいかも, ただその場合Battleだけ扱いが難しい AssembleUnitも
テスト書き直し?
Abilityをconfigにする? これは難しいしやるメリットがあんまりなさそう...

各コマンド実装中
1. [x] player_commands から先頭のデータを shift して読み取り, 空のコマンドデータをpush (ここは後々Coreに移してもいいかも)
2. [x] command id に対応する処理を呼び出し
Game::Command:: 以下に作成 共通モジュールつくって requires_country, cost をチェックして実行 has command_dto method execute

コマンド実装リスト
- [x] 何もしない
- [x] 農業開発
- [ ] 商業発展
- [ ] 技術開発
- [ ] 城壁強化
- [ ] 城壁耐久力強化
- [ ] 米施し
- [ ] 徴兵
- [ ] 兵士訓練
- [ ] 城の守備
- [ ] 戦争
- [ ] 登用
- [ ] 能力強化
- [ ] 米売買
- [ ] 武器購入
- [ ] 書物購入
- [ ] 移動
- [ ] 集合
- [ ] 仕官
