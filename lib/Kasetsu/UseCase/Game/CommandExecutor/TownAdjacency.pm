package Kasetsu::UseCase::Game::CommandExecutor::TownAdjacency;
use Kasetsu::Base;
use Exporter qw( import );
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use List::Util qw( max );

our @EXPORT_OK = qw( are_adjacent );

install_sub are_adjacent => [ InstanceOf[TownDTO], InstanceOf[TownDTO] ], Bool, sub ($town1, $town2) {
  max( abs($town1->x - $town2->x), abs($town1->y - $town2->y) ) == 1;
};

1;

__END__

=encoding utf8

=head1 Kasetsu::UseCase::Game::CommandExecutor::TownAdjacency

=head1 DESCRIPTION

  街が隣接しているかどうかを判定するクラス

=cut

