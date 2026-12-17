package Kasetsu::UseCase::Game::CommandExecutor::Player;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with qw(
  Kasetsu::UseCase::Core::Player::WithWeaponRole
  Kasetsu::UseCase::Core::Player::WithBookRole
  Kasetsu::UseCase::Core::Player::WithTownRole
);

use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player::Ability';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player::Abilities';
use aliased 'Kasetsu::UseCase::Game::PlayerLogger';

use Types::Common::Numeric qw( PositiveOrZeroInt );

BEGIN {
  has dto => (
    is       => 'ro',
    isa      => InstanceOf[PlayerDTO],
    handles  => [ map { $_->name } PlayerDTO->meta->get_all_attributes ],
    required => 1,
  );
}

has abilities => (
  is      => 'ro',
  isa     => InstanceOf[Abilities],
  lazy    => 1,
  builder => '_build_abilities',
);

sub _build_abilities($self) {
  Abilities->new(
    force => Ability->new(
      value => $self->force,
      exp   => $self->abilities_exp->force,
    ),
    intellect => Ability->new(
        value => $self->intellect,
        exp   => $self->abilities_exp->intellect,
    ),
    leadership => Ability->new(
        value => $self->leadership,
        exp   => $self->abilities_exp->leadership,
    ),
    popular => Ability->new(
        value => $self->popular,
        exp   => $self->abilities_exp->popular,
    ),
  );
}

my @abilities = (
  +{
    name_en => 'force',
    name_ja => '武力',
  },
  +{
    name_en => 'intellect',
    name_ja => '知力',
  },
  +{
    name_en => 'leadership',
    name_ja => '統率力',
  },
  +{
    name_en => 'popular',
    name_ja => '人望',
  },
);
my $GrowthAbilityNameAndValue = Dict[
  name_en => Enum[ map { $_->{name_en} } @abilities ],
  name_ja => Enum[ map { $_->{name_ja} } @abilities ],
  growth_value => PositiveOrZeroInt 
];

install_method apply_growth_abilities => [], ArrayRef[$GrowthAbilityNameAndValue], sub ($self) {
  my @growth_ability_name_and_values = 
    grep { $_->{growth_value} > 0 }
    map {
      my $ability_name_en = $_->{name_en};
      +{
        name_en => $ability_name_en,
        name_ja => $_->{name_ja},
        growth_value => $self->abilities->$ability_name_en->apply_growth(),
      }
    }
    @abilities;

  for my $ability_name_en ( map { $_->{name_en} } @abilities ) {
    $self->$ability_name_en($self->abilities->$ability_name_en->value);
    $self->abilities_exp->$ability_name_en($self->abilities->$ability_name_en->exp);
  }

  \@growth_ability_name_and_values;
};

__PACKAGE__->meta->make_immutable;

1;
