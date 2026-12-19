package Kasetsu::UseCase::Core::Player::WithCountryRole::Country;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';

has dto => (
  is       => 'ro',
  isa      => InstanceOf[CountryDTO],
  handles  => [ map { $_->name } CountryDTO->meta->get_all_attributes ],
  required => 1,
);

install_method is_null => [], Bool, sub ($self) {
  $self->id == 0;
};

__PACKAGE__->meta->make_immutable;

1;
