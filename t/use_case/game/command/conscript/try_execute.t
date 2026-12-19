# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Conscript';
use Time::Piece;

# 0: 雑兵, 1: 弓兵
my %soldier_of_id = map { $_->id => $_ } PerlFileDatabase->database->get_file('soldiers')->get_all_rows()->@*;
my $archer_required_technology = $soldier_of_id{1}->required_technology;

# 今の兵種は 0 (雑兵). 滞在している都市の技術では雑兵しか徴兵できない
my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id            => 'player',
    leadership    => 60,
    soldier_count => 10,
    money         => 10000,
    town_index    => 0,
    ($args{player} // {})->%*,
  });

  Conscript->new(
    player_command => DTOFactory->create(player_commands => {
      extra_2 => 0,  # 兵種
      extra_3 => 30, # 人数
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 10, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [
      DTOFactory->create(towns => { index => 0, farmer => 1000, loyalty => 50, technology => 0, ($args{town} // {})->%* }),
    ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '条件を満たせば徴兵できる' => sub {
  is create_command()->try_execute(), undef;
};

subtest '兵士数が最大' => sub {
  my %player = (soldier_count => 60);
  is create_command(player => \%player)->try_execute(), '【軍事】:兵士数が最大です。';
  is create_command(
    player         => \%player,
    player_command => { extra_2 => 1 },
    town           => { technology => $archer_required_technology },
  )->try_execute(), undef, '別の兵種なら徴兵できる';
};

subtest '資金' => sub {
  my $cost = $soldier_of_id{0}->price * 30;
  is create_command(player => { money => $cost })->try_execute(), undef, '費用とちょうど同じなら徴兵できる';
  is create_command(player => { money => $cost - 1 })->try_execute(), '【軍事】:所持金がたりません。';
};

subtest '技術' => sub {
  my %player_command = (extra_2 => 1);
  is create_command(player_command => \%player_command, town => { technology => $archer_required_technology })->try_execute(), undef,
    '兵種に必要な技術とちょうど同じなら徴兵できる';
  is create_command(player_command => \%player_command, town => { technology => $archer_required_technology - 1 })->try_execute(),
    '【軍事】:技術がたりません。';
};

subtest '農民' => sub {
  is create_command(town => { farmer => 150 })->try_execute(), undef, '徴兵する人数の5倍ちょうどなら徴兵できる';
  is create_command(town => { farmer => 149 })->try_execute(), '【軍事】:農民がたりません。';
};

subtest '民忠' => sub {
  is create_command(town => { loyalty => 3 })->try_execute(), undef, '徴兵する人数の1/10ちょうどなら徴兵できる';
  is create_command(town => { loyalty => 2 })->try_execute(), '【軍事】:農民が拒否しました。';
};

done_testing;
