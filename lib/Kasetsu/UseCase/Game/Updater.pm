package Kasetsu::UseCase::Game::Updater;
use Kasetsu::Base;
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';

my $INDEX_INI = load('./script/ini_file/index.ini');

sub main {
  my $db = TextDatabase->database;
  my $game_date_file = $db->get_collection('game_date');
}

sub update {
}

1;
