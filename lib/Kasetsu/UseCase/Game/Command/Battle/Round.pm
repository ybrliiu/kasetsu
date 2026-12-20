package Kasetsu::UseCase::Game::Command::Battle::Round;
use Kasetsu::Base;
use Mouse;

use Exporter qw( import );
our @EXPORT_OK = qw( RoundResult );

use aliased 'Kasetsu::UseCase::Game::Command::Battle::Runner::Player' => 'RunnerPlayer';

use constant RoundResult => Dict[
  result              => Enum[qw( win lose undecided )],
  attacker_casualties => PositiveOrZeroInt,
  defender_casualties => PositiveOrZeroInt,
];

has attacker => (
  is       => 'ro',
  isa      => InstanceOf[RunnerPlayer],
  required => 1,
);

has defender => (
  is       => 'ro',
  isa      => InstanceOf[RunnerPlayer],
  required => 1,
);

install_method resolve => [], RoundResult, sub ($self) {
  my ($attacker, $defender) = ($self->attacker, $self->defender);

  my $defender_casualties = $defender->take_damage( $attacker->roll_deal_damage() );
  if ($defender->soldier_count <= 0) {
    return +{
      result              => 'win',
      attacker_casualties => 0,
      defender_casualties => $defender_casualties,
    };
  }

  my $attacker_casualties = $attacker->take_damage( $defender->roll_deal_damage() );
  if ($attacker->soldier_count <= 0) {
    return +{
      result              => 'lose',
      attacker_casualties => $attacker_casualties,
      defender_casualties => $defender_casualties,
    };
  }

  return +{
    result              => 'undecided',
    attacker_casualties => $attacker_casualties,
    defender_casualties => $defender_casualties,
  };
};

__PACKAGE__->meta->make_immutable;

1;

