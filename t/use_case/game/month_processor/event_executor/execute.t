use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';

use aliased 'Kasetsu::UseCase::Game::MonthProcessor::EventExecutor';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( towns game_date game_log game_summary_log )]);
my $towns_file = $db->get_collection('towns');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $_event_executor_mock = mock EventExecutor, => ( override => [ _is_hit_event => sub { 1 } ] );
my $game_date = DTOFactory->create(game_date => +{ elapsed_year => 2, month => 3 });
my $time = Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S');

subtest 'いなごの大群' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 0 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      farm => 1000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
  is $town->farm, 800;

  $towns_file->delete_all_rows();
};

subtest '洪水' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 1 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      farm => 1000,
      business => 1000,
      wall => 1000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
  is $town, object {
    call farm => 900;
    call business => 900;
    call wall => 900;
  };

  $towns_file->delete_all_rows();
};

subtest '疫病' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 2 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      farmer => 1000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
  is $town->farmer, 800;

  $towns_file->delete_all_rows();
};

subtest '豊作' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 3 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      farm => 1000,
      farm_max => 2000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
  is $town->farm, 1200;

  $towns_file->delete_all_rows();
};

subtest '大地震' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 4 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      farm => 1000,
      business => 1000,
      wall => 1000,
      farmer => 1000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
    is $town, object {
        call farm => 800;
        call business => 800;
        call wall => 800;
        call farmer => 900;
    };

  $towns_file->delete_all_rows();
};

subtest '商店の賑わい' => sub {
  my $_mock = mock EventExecutor, => ( override => [ _choose_event_index => sub { 5 } ] );
  $towns_file->store_all_rows([
    DTOFactory->create(towns => +{
      index => 0,
      business => 1000,
      business_max => 2000,
      farmer => 1000,
      farmer_max => 2000,
    }),
  ]);

  EventExecutor->execute($game_date, $time);

  my $town = $towns_file->fetch_row_by_index(0);
    is $town, object {
        call business => 1100;
        call farmer => 1100;
    };

  $towns_file->delete_all_rows();
};

done_testing;
