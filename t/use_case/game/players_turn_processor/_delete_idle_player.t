use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';

my @collection_names = qw( players player_logs player_commands );
my ($db, $_temp_files) = DatabaseBuilder->build(\@collection_names);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $player = DTOFactory->create(players => +{ id => 'idle' });
$db->get_collection('players')->file_of_id($player->id)->touch();
$db->get_collection('player_logs')->file_of_id($player->id)->touch();
$db->get_collection('player_commands')->file_of_id($player->id)->touch();

PlayersTurnProcessor->_delete_idle_player($player);

ok !$db->get_collection('players')->file_of_id('idle')->is_exists(), 'プレイヤーファイルが削除される';
ok !$db->get_collection('player_logs')->file_of_id('idle')->is_exists(), 'プレイヤーログファイルが削除される';
ok !$db->get_collection('player_commands')->file_of_id('idle')->is_exists(), 'プレイヤーコマンドファイルが削除される';

done_testing;
