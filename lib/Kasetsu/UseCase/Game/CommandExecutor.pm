package Kasetsu::UseCase::Game::CommandExecutor;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerCommandDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerCommand';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';

use Time::Piece;

install_method execute => [ InstanceOf[PlayerDTO], InstanceOf[PlayerLogger] ], Any, sub ($class, $player, $player_logger) {
  my $db = TextDatabase->database;

  # store_all_rows が LogFile から使えるの違和感がある file_type: CommandFile を新しく作るのもありかも
  my $player_command_file = $db->get_collection('player_commands')->file_of_id($player->id);
  my @player_commands = $player_command_file->fetch_all_rows()->@*;
  my $exec_player_command = shift @player_commands;
  push @player_commands, PlayerCommandDTO->new(command_id => 0);
  $player_command_file->store_all_rows(\@player_commands);

  my $pdb = PerlFileDatabase->database;
  my $command_dto = $pdb->get_file('commands')->get_row($exec_player_command->command_id);
  die 'コマンドデータが存在しません' unless defined $command_dto;

  my $command_class = +{
    # 0 => None,
    # 1 => DevelopFarm,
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
  }->{ $command_dto->index };
  $command_class->new(
    command_dto   => $command_dto,
    player        => $player,
    player_logger => $player_logger
  )->execute();
};

1;

__END__

各コマンド実装中
- [ ] Command の index と id の扱い どうするか Countryも
  - 結局 idから引きたい画面は多そう 一旦 UseCase::Core::Commands::GetRowOfId あたりに関数を置いて利用するか... store はid不要なはず
  - Commandデータにidを追加
  - Countryも同様に
- [ ] Command実行用Playerの作成が必要
  + weapon
  + book
  + ability?
- [ ] 放置プレイヤー削除処理はPlayersUpdaterにおまかせ

1. [ ] player_commands から先頭のデータを shift して読み取り, 空のコマンドデータをpush (ここは後々Coreに移してもいいかも)
2. [ ] command id に対応する処理を呼び出し
Game::Command:: 以下に作成 共通モジュールつくって requires_country, cost をチェックして実行 has command_dto method execute

コマンド実装リスト
- [ ] 何もしない
- [ ] 農業開発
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
