package Kasetsu::Infrastructure::PerlFileDatabase;
use Kasetsu::Base;
use Kasetsu::Infrastructure::PerlFileDatabase::Declare;

# コマンド一覧 ini_file/com_list.ini では管理し辛いので移行
file {
  name 'commands';
  path './config/commands.pl';
  record {
    dto_class 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';
    attribute index => Int;
    column id                           => Int;
    column name_ja                      => Str;
    column requires_own_town_to_execute => Bool;
    column money_cost                   => Int;
    column rice_cost                    => Int;
    column category                     => Str;
    column requires_extra_on_input      => Bool;
    column requires_unlock_to_execute   => Bool;
  };
};

file {
  name 'soldiers';
  path './config/soldiers.pl';
  record {
    dto_class 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Soldier';
    attribute index => Int;
    column id                  => Int;
    column name_ja             => Str;
    column price               => Int;
    column required_technology => Int;
    column attack_power        => Str;
    column defense_power       => Str;
  };
};

1;
