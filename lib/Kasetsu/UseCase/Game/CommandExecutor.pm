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
  my $player_command_file = $db->get_collection('player_commands')->file_of_id($player->id);
  my @player_commands = $player_command_file->fetch_all_rows()->@*;
  my $player_command_dto = shift @player_commands;
  push @player_commands, PlayerCommandDTO->new(command_id => 0);
  $player_command_file->store_all_rows(\@player_commands);
  # store_all_rows が LogFile から使えるの違和感がある
  # CommandFile を新しく作る?

  my $pdb = PerlFileDatabase->database;
  my $command_dto = $pdb->get_file('commands')->get_row($player_command_dto->command_id);
  die 'コマンドデータが存在しません' unless defined $command_dto;

  my $command_class = +{
    # 0 => None,
    # 1 => FarmDevelopment,
    # 2 => ,
    # 3 => ,
    # 8 => Rice
  }->{ $command_dto->index };
  $command_class->new(
    command_dto   => $command_dto,
    player        => $player,
    player_logger => $player_logger
  )->execute();
};

1;

__END__

- player のデータは毎回ループごとに読み取るべき 相手プレイヤーのデータを更新するコマンドがある場合, ループ内で player を更新してしまうと相手プレイヤーのデータが古いままになってしまう
- ロジックとファイルの読み書きを分離できていない箇所を分離する(ログ以外) SalaryReceiver と _increment_months_after_establish_of_countries が該当
- ロジックとファイルの読み書き分離のルールを architecture.md に追記する
- コマンドの実装は まずコマンド向けにファイルを読み書きする処理と, 純粋にデータ操作のみの処理を分離して作成すると良さそう

package Kasetsu::UseCase::Game::Command::Role;
requires qw( execute );

package Kasetsu::UseCase::Game::Command::Idle;

package Kasetsu::UseCase::Game::Command::ActiveRole;
use Kasetsu::Base;
use Mouse;

install_method execute => [], Any, sub ($self) {
  $self->fetch();
  $self->apply_effect();
  $self->store();
};

requires qw( fetch apply_effect store );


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
