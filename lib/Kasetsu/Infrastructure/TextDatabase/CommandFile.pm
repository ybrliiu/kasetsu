package Kasetsu::Infrastructure::TextDatabase::CommandFile;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;
BEGIN { extends 'Kasetsu::Infrastructure::TextDatabase::File' }

use Encode qw( encode_utf8 decode_utf8 );

has max_lines => (
  is       => 'ro',
  isa      => Int,
  required => 1,
);

sub fetch_rows {
  state $c = compile(Invocant, Int);
  my ($self, $num) = $c->(@_);

  open my $fh, '<', $self->path or die $!;
  my $count = 0;
  my @rows;
  while (my $line = <$fh>) {
    chomp $line;
    push @rows, $self->decoder->decode(decode_utf8 $line);
    last if ++$count == $num;
  }
  \@rows;
}

sub fetch_all_rows {
  my $self = shift;
  open my $fh, '<', $self->path or die $!;
  my @lines = <$fh>;
  chomp @lines;
  my @rows =
    map { $self->decoder->decode(decode_utf8 $lines[$_]) }
    0 .. $#lines;
  \@rows;
}

sub store_all_rows {
  my $self = shift;
  my $dto_class = $self->record->dto_class;
  state %validator_of_dto_class;
  $validator_of_dto_class{$dto_class} //= compile(ArrayRef[ InstanceOf[$dto_class] ]);
  my ($rows) = $validator_of_dto_class{$dto_class}->(@_);

  splice @$rows, $self->max_lines;

  my @lines =
    map { "$_\n" }
    map { encode_utf8( $self->encoder->encode($_) ) } @$rows;
  $self->data_saver->save_data(\@lines);
}

sub delete_all_rows {
  my $self = shift;
  $self->data_saver->save_data([]);
}

__PACKAGE__->meta->make_immutable;

1;
