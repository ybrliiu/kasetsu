package Kasetsu::Infrastructure::Core::Logger;
use Kasetsu::Base;
use Exporter 'import';

use aliased 'Kasetsu::Infrastructure::TextDatabase';

our @EXPORT_OK = qw( log_game log_game_summary );

sub log_game {
  state $c = compilte(Str, InstanceOf['Time::Piece']);
  my ($message, $time) = $c->(@_);

  my $log_file = TextDatabase->database->get_collection('game_log');
  $log_file->append_row("$message(@{[ $time->strftime('%d日%H時%M分%S秒') ]})");
}

sub log_game_summary {
  state $c = compilte(Str, InstanceOf['Time::Piece']);
  my ($message, $time) = $c->(@_);

  my $log_file = TextDatabase->database->get_collection('game_summary_log');
  # TextDatabase は現状HTMLのコードを強制エスケープしているので, セパレータ <> , あたりだけをエスケープする仕組みに変更する必要あり
  $log_file->append_row("<strong>$message</strong>(@{[ $time->strftime('%d日%H時%M分%S秒') ]})");
}

1;
