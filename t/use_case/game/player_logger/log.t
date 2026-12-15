# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( player_logs )]);
my $player_logs_dir = $db->get_collection('player_logs');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $time = Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S');

my sub create_logger ($player_id) {
  # ログファイルが存在しないと追記できないため空のファイルを用意する
  my $log_path = $player_logs_dir->file_of_id($player_id)->path;
  open my $fh, '>', $log_path or die $!;
  close $fh;

  PlayerLogger->new(
    player    => PlayerDTO->new(id => $player_id),
    game_date => GameDateDTO->new(month => 7),
    time      => $time,
  );
}

# 新しいログが先頭
my sub fetch_log_lines ($player_id) {
  [ map { $_->line } $player_logs_dir->file_of_id($player_id)->fetch_all_rows()->@* ];
}

subtest 'メッセージの後ろに時刻を付けて記録する' => sub {
  my $logger = create_logger('a');

  $logger->log('メッセージ');

  is fetch_log_lines('a'), [ 'メッセージ(12日10時20分30秒)' ];
};

subtest '新しいログは先頭に追記される' => sub {
  my $logger = create_logger('a');

  $logger->log('1つ目');
  $logger->log('2つ目');

  is fetch_log_lines('a'), [ '2つ目(12日10時20分30秒)', '1つ目(12日10時20分30秒)' ];
};

subtest 'プレイヤー自身のログファイルにだけ記録する' => sub {
  my $logger = create_logger('a');
  create_logger('b');

  $logger->log('メッセージ');

  is fetch_log_lines('a'), [ 'メッセージ(12日10時20分30秒)' ];
  is fetch_log_lines('b'), [], '他のプレイヤーのログには残らない';
};

done_testing;
