package Kasetsu::UseCase::Game::PlayerLogger;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase::LogFile';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant PlayerLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerLog';

use Encode qw( decode_utf8 );

has player => (
  is       => 'ro',
  isa      => InstanceOf[PlayerDTO],
  required => 1,
);

has game_date => (
  is       => 'ro',
  isa      => InstanceOf[GameDateDTO],
  required => 1,
);

has time => (
  is       => 'ro',
  isa      => InstanceOf['Time::Piece'],
  required => 1,
);

has _log_file => (
  is      => 'ro',
  isa     => InstanceOf[LogFile],
  lazy    => 1,
  default => sub ($self) {
    Kasetsu::Infrastructure::TextDatabase
      ->database
      ->get_collection('player_logs')
      ->file_of_id($self->player->id);
  },
);

install_method log => Str, Any, sub ($self, $message) {
  my $line = "$message(@{[ decode_utf8 $self->time->strftime('%d日%H時%M分%S秒') ]})";
  my $log_dto = PlayerLogDTO->new(line => $line);
  $self->_log_file->append_row($log_dto);
};

install_method log_with_month => Str, Any, sub ($self, $message) {
  my $line =
    $self->game_date->month
    . "月：${message}(@{[ decode_utf8( $self->time->strftime('%d日%H時%M分%S秒') ) ]})";
  my $log_dto = PlayerLogDTO->new(line => $line);
  $self->_log_file->append_row($log_dto);
};

1;
