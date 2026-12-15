package Kasetsu::UseCase::Core::Logger;
use Kasetsu::Base;
use Exporter 'import';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant GameLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameLog';
use constant GameSummaryLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameSummaryLog';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerLog';

use Encode qw( decode_utf8 );

our @EXPORT_OK = qw( log_game log_game_summary log_player );

install_sub log_game => [ Str, InstanceOf['Time::Piece'] ], Any, sub ($message, $time) {
  my $log_file = TextDatabase->database->get_collection('game_log');
  $log_file->append_row( GameLogDTO->new(line => "$message(@{[ decode_utf8 $time->strftime('%d日%H時%M分%S秒') ]})") );
};

install_sub log_game_summary => [ Str, InstanceOf['Time::Piece'] ], Any, sub ($message, $time) {
  my $log_file = TextDatabase->database->get_collection('game_summary_log');
  # TextDatabase は現状HTMLのコードを強制エスケープしているので, セパレータ <> , あたりだけをエスケープする仕組みに変更する必要あり
  $log_file->append_row( GameSummaryLogDTO->new(line => "<strong>$message</strong>(@{[ decode_utf8 $time->strftime('%d日%H時%M分%S秒') ]})") );
};

install_sub log_player => [ InstanceOf[PlayerDTO], Str, InstanceOf['Time::Piece'] ], Any, sub ($player, $message, $time) {
  my $log_file = TextDatabase->database->get_collection('player_logs')->file_of_id($player->id);
  $log_file->append_row( PlayerLogDTO->new(line => "$message(@{[ decode_utf8 $time->strftime('%d日%H時%M分%S秒') ]})") );
};

1;
