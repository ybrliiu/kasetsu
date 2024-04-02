package Kasetsu::Infrastructure::TextDatabase::PerlFile::Encoder;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );

has record => (
  is       => 'ro',
  isa      => RecordType,
  required => 1,
);

sub encode {
  my $self = shift;
  my $dto_class = $self->record->dto_class;
  state %validator_of_dto_class;
  $validator_of_dto_class{$dto_class} //= compile(InstanceOf[$dto_class]);
  my ($dto) = $validator_of_dto_class{$dto_class}->(@_);
}

__PACKAGE__->meta->make_immutable;

1;
