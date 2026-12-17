package Kasetsu::UseCase::Core::Player::WithWeaponRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant WeaponDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Weapon';

requires 'weapon_index';

has weapon => (
  is      => 'ro',
  isa     => InstanceOf[WeaponDTO],
  lazy    => 1,
  builder => sub ($self) {
    TextDatabase->database
      ->get_collection('weapons')
      ->fetch_row_by_index($self->weapon_index);
  },
);

1;
