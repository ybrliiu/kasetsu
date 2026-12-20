package Kasetsu::UseCase::Core::Player::WithCountryRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';
use aliased 'Kasetsu::UseCase::Core::MaybeCountry';
use aliased 'Kasetsu::UseCase::Core::MaybeCountryFactory';

use List::Util qw( first );

requires 'country_id';

has countries => (
  is       => 'ro',
  isa      => ArrayRef[ InstanceOf[CountryDTO] ],
  required => 1,
);

has country => (
  is      => 'ro',
  isa     => InstanceOf[MaybeCountry],
  lazy    => 1,
  builder => '_build_country',
);

install_method _build_country => [], InstanceOf[MaybeCountry], sub ($self) {
  if ( $self->country_id == 0 ) {
    MaybeCountryFactory->create_none_country();
  }
  else {
    my $dto = first { $_->id == $self->country_id } $self->countries->@*;
    defined $dto ? MaybeCountry->new(dto => $dto) : MaybeCountryFactory->create_none_country;
  }
};

install_method has_country => [], Bool, sub ($self) {
  $self->country->is_exists();
};

1;
