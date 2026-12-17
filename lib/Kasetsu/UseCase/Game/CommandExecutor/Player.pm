package Kasetsu::UseCase::Game::CommandExecutor::Player;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player::Ability';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player::Abilities';
use aliased 'Kasetsu::UseCase::Game::PlayerLogger';

BEGIN { extends 'Kasetsu::Infrastructure::TextDatabase::DTO::Player' }

with qw(
  Kasetsu::UseCase::Core::Player::WithWeaponRole
  Kasetsu::UseCase::Core::Player::WithBookRole
);

has abilities => (
  is      => 'ro',
  isa     => InstanceOf[Abilities],
  lazy    => 1,
  builder => '_build_abilities',
);

sub _build_abilities($self) {
  Abilities->new(
    force => Ability->new(
      value => $self->player->force,
      exp   => $self->player->abilities_exp->force,
    ),
    intellect => Ability->new(
        value => $self->player->intellect,
        exp   => $self->player->abilities_exp->intellect,
    ),
    leadership => Ability->new(
        value => $self->player->leadership,
        exp   => $self->player->abilities_exp->leadership,
    ),
    popular => Ability->new(
        value => $self->player->popular,
        exp   => $self->player->abilities_exp->popular,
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

install_method apply_growth_abilities => InstanceOf[PlayerLogger], Any, sub ($self, $logger) {
  for my $ability (@abilities) {
    my $ability_name_en = $ability->{name_en};
    my $growth_value = $self->abilities->$ability_name_en->apply_growth();
    next if $growth_value == 0;
    $self->$ability_name_en($self->$ability_name_en);
    $self->abilities_exp->$ability_name_en($self->abilities->$ability_name_en->exp);
    $logger->log_with_month("<font color=red>【上昇】</font>:$ability->{name_ja}の武力が${growth_value}上がった！");
  }
};

__PACKAGE__->meta->make_immutable;

1;
