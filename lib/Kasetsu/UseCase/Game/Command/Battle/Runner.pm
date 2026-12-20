package Kasetsu::UseCase::Game::Command::Battle::Runner;
use Kasetsu::Base;
use Mouse;

use Exporter qw( import );
our @EXPORT_OK = qw( BattleResult );

use constant BattlePlayerRole => 'Kasetsu::UseCase::Game::Command::Battle::PlayerRole';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Attacker';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Defender';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::DefenderLogger';
use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Round' => 'Round', 'RoundResult';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Runner::Player' => 'RunnerPlayer';

use List::Util qw( sum0 max );

use constant MAX_ROUNDS => 50;

use constant BattleResult => Dict[
  result              => Enum[qw( win lose )],
  attacker_casualties => PositiveOrZeroInt,
  defender_casualties => PositiveOrZeroInt,
];

has attacker => (
  is       => 'ro',
  isa      => InstanceOf[Attacker],
  required => 1,
);

has attacker_logger => (
  is       => 'ro',
  isa      => InstanceOf[PlayerLogger],
  required => 1,
);

has defender => (
  is       => 'ro',
  isa      => InstanceOf[Defender],
  required => 1,
);

has defender_logger => (
  is       => 'ro',
  isa      => InstanceOf[DefenderLogger],
  required => 1,
);

install_method run => [], BattleResult, sub ($self) {
  my @round_results;
  my $attacker = RunnerPlayer->new(
    dto             => $self->attacker->dto,
    max_deal_damage => $self->calc_max_damage($self->attacker, $self->defender),
  );
  my $defender = RunnerPlayer->new(
    dto             => $self->defender->dto,
    max_deal_damage => $self->calc_max_damage($self->defender, $self->attacker),
  );
  for my $current_round ( 0 .. MAX_ROUNDS - 1 ) {
    my $round = Round->new(
      attacker => $attacker,
      defender => $defender,
    );
    my $round_result = $round->resolve();
    push @round_results, $round_result;

    my $msg = $self->round_result_msg($current_round, $round_result);
    $self->attacker_logger->log($msg);
    $self->defender_logger->log($msg);

    last if $round_result->{result} ne 'undecided';
  }

  return +{
    result              => $round_results[-1]->{result} eq 'win' ? 'win' : 'lose',
    attacker_casualties => sum0( map { $_->{attacker_casualties} } @round_results ),
    defender_casualties => sum0( map { $_->{defender_casualties} } @round_results ),
  };
};

install_method calc_max_damage => [
  ConsumerOf[BattlePlayerRole], ConsumerOf[BattlePlayerRole]
], PositiveOrZeroInt, sub ($self, $player1, $player2) {
  my $power_diff = $player1->calc_attack_power() - $player2->calc_defense_power();
  max( int( $power_diff / 8 ), 0 );
};

install_method round_result_msg => [ PositiveOrZeroInt, RoundResult ], Str, sub ($self, $round_number, $round_result) {
  "ターン<font color=red>${round_number}</font>:"
    . $self->attacker->name. " " . $self->attacker->soldier->name_ja . " "
    . $self->attacker->soldier_count . "人 ↓(-$round_result->{attacker_casualties}) |"
    . $self->defender->name. " " . $self->defender->soldier->name_ja . " "
    . $self->defender->soldier_count . "人 ↓(-$round_result->{defender_casualties})";
};

no Mouse;
__PACKAGE__->meta->make_immutable;

1;
