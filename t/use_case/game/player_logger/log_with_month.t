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

# ログファイルが存在しないと追記できないため空のファイルを用意する
my $log_path = $player_logs_dir->file_of_id('a')->path;
open my $fh, '>', $log_path or die $!;
close $fh;

my $logger = PlayerLogger->new(
  player    => PlayerDTO->new(id => 'a'),
  game_date => GameDateDTO->new(month => 7),
  time      => $time,
);

$logger->log_with_month('メッセージ');

is(
  [ map { $_->line } $player_logs_dir->file_of_id('a')->fetch_all_rows()->@* ],
  [ '7月:メッセージ(12日10時20分30秒)' ],
  '先頭に月(半角コロン区切り), 末尾に時刻を付けて記録する',
);

done_testing;
