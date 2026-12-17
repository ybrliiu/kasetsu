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

use Time::Piece;
use List::Util qw( first );

install_method execute => [ InstanceOf[PlayerDTO], InstanceOf[PlayerLogger] ], Any, sub ($class, $player, $player_logger) {
  my $db = TextDatabase->database;

  # store_all_rows が LogFile から使えるの違和感がある file_type: CommandFile を新しく作るのもありかも
  my $player_command_file = $db->get_collection('player_commands')->file_of_id($player->id);
  my @player_commands = $player_command_file->fetch_all_rows()->@*;
  my $exec_player_command = shift @player_commands;
  push @player_commands, PlayerCommandDTO->new(
    command_id => 0,
    map { $_ => '' } qw( description entered_at extra_1 extra_2 extra_3 extra_4 )
  );
  $player_command_file->store_all_rows(\@player_commands);

  my $pdb = PerlFileDatabase->database;
  my $command_dto =
    first { $_->id == $exec_player_command->command_id }
    $pdb->get_file('commands')->get_all_rows()->@*;
  die 'コマンドデータが存在しません' unless defined $command_dto;

  my $command_class = +{
    1 => DevelopFarm,
    # 2 => DevelopBusiness,
    # 3 => ReinforceWall,
    # 8 => DistributeRice,
    # 10 => Conscript,
    # 11 => TrainSoldiers,
    # 12 => Garrison,
    # 18 => Invade,
    # 19 => TradeRice,
    # 20 => Move,
    # 21 => JoinCountry,
    # 22 => BuyWeapon,
    # 23 => BuyBook,
    # 25 => RecruitPlayer,
    # 27 => AbilityImprovement,
    # 28 => AssembleUnit,
    # 29 => DevelopTechnology,
    # 30 => ReinforceWallDurability,
  }->{ $command_dto->id };
  if ( !defined $command_class ) {
    $player->idle_turns( $player->idle_turns + 1 );
    $player_logger->log_with_month("何も実行しませんでした。");
    return;
  }

  my $command_executor_player = CommandExecutorPlayer->new(dto => $player);
  $command_class->new(
    command_dto   => $command_dto,
    player        => $command_executor_player,
    player_logger => $player_logger
  )->execute();

  my $growth_ability_name_and_values = $command_executor_player->apply_growth_abilities();
  for my $growth_ability_name_and_value (@$growth_ability_name_and_values) {
    my ($ability_name_ja, $growth_value) = @$growth_ability_name_and_value{qw( name_ja growth_value )};
    $player_logger->log_with_month("<font color=red>【上昇】</font>:@{[ $player->name ]}の${ability_name_ja}が${growth_value}上がった！");
  }
};

1;

__END__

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
