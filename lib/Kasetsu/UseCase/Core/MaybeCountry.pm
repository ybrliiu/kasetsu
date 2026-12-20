package Kasetsu::UseCase::Core::MaybeCountry;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use Kasetsu::Infrastructure::TextDatabase;
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';

has dto => (
  is       => 'ro',
  isa      => InstanceOf[CountryDTO],
  handles  => [ map { $_->name } CountryDTO->meta->get_all_attributes ],
  required => 1,
);

install_method is_exists => [], Bool, sub ($self) {
  $self->id != 0;
};

__PACKAGE__->meta->make_immutable;

1;

__END__

CountryDTO をラップして無所属国と存在する国家を同じように扱えるようにしたクラス

